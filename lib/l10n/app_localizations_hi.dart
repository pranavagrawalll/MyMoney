// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'MyMoney';

  @override
  String mainDisabledFeatureMessage(String feature) {
    return '$feature एडमिन द्वारा बंद है।';
  }

  @override
  String get mainDisabledFeatureUnavailable => 'यह सुविधा अभी उपलब्ध नहीं है।';

  @override
  String get mainMaintenanceBackSoon => 'हम जल्द वापस आएँगे';

  @override
  String mainFeatureDisabledByAdmin(String feature) {
    return '$feature एडमिन द्वारा बंद है।';
  }

  @override
  String get mainFeatureBankImport => 'बैंक स्टेटमेंट इम्पोर्ट';

  @override
  String get mainGenericFeature => 'यह सुविधा';

  @override
  String get mainEmergencyReasonRequired => 'आपातकाल का कारण दर्ज करें।';

  @override
  String mainAccountMethodNotFound(String method) {
    return '$method के लिए कोई सक्रिय खाता नहीं मिला।';
  }

  @override
  String mainTransferSuccess(String amount) {
    return '$amount ट्रांसफ़र किया गया। कुल शेष राशि अपरिवर्तित है।';
  }

  @override
  String get mainTransferAccountsRequired =>
      'ट्रांसफ़र करने के लिए कम से कम दो सक्रिय खाते बनाएँ।';

  @override
  String get mainSelectedAccountNotFound => 'चुना हुआ खाता नहीं मिला।';

  @override
  String mainEditEmergencyFailed(String error) {
    return 'आपातकालीन भुगतान संपादित नहीं हो सका: $error';
  }

  @override
  String mainDeleteTransactionFailed(String error) {
    return 'लेन-देन हटाया नहीं जा सका: $error';
  }

  @override
  String mainMoveTransactionsFailed(String error) {
    return 'चुने हुए लेन-देन हटाए नहीं जा सके: $error';
  }

  @override
  String mainStatementImporterFailed(String error) {
    return 'स्टेटमेंट इम्पोर्टर नहीं खुल सका: $error';
  }

  @override
  String get mainBudgetExceededTitle => 'बजट सीमा पार हो गई';

  @override
  String get mainBudgetWarningTitle => 'बजट चेतावनी — 80% उपयोग हुआ';

  @override
  String mainAlertSpent(String amount) {
    return 'खर्च: $amount';
  }

  @override
  String mainAlertLimit(String amount) {
    return 'बजट सीमा: $amount';
  }

  @override
  String mainAlertRemaining(String amount) {
    return 'बाकी: $amount';
  }

  @override
  String get mainBudgetExceededBody =>
      'आप इस बजट की सीमा पार कर चुके हैं। बाकी खर्च की समीक्षा करें।';

  @override
  String get mainBudgetWarningBody =>
      'आपने इस बजट का कम से कम 80% उपयोग कर लिया है। बाकी खर्च पर नज़र रखें।';

  @override
  String get mainGotIt => 'समझ गया';

  @override
  String get mainViewBudget => 'बजट देखें';

  @override
  String get mainAutopayReminderTitle => 'आगामी ऑटो-डेबिट रिमाइंडर';

  @override
  String get mainAutopayReminderIntro =>
      'निर्धारित ऑटोपे से पहले न्यूनतम आवश्यक शेष राशि बनाए रखें:';

  @override
  String mainAutopayDueItem(
    String name,
    String amount,
    String when,
    String account,
  ) {
    return '$name ($amount) $when देय है। $account में न्यूनतम शेष रखें।';
  }

  @override
  String mainAutopayLowBalance(String balance) {
    return 'मौजूदा शेष: $balance — कम!';
  }

  @override
  String get mainViewAutopay => 'ऑटो-डेबिट देखें';

  @override
  String mainTransferTitle(String from, String to) {
    return 'ट्रांसफ़र: $from → $to';
  }

  @override
  String get mainExitTitle => 'MyMoney बंद करें?';

  @override
  String get mainExitContent =>
      'आपके सहेजे हुए लेन-देन और खाते का डेटा सुरक्षित रहेगा। क्या आप ऐप बंद करना चाहते हैं?';

  @override
  String get mainExitButton => 'बंद करें';

  @override
  String get mainSearchTooltip => 'MyMoney में कहीं भी खोजें';

  @override
  String get mainQuickAddTitle => 'MyMoney में तुरंत जोड़ें';

  @override
  String get mainDisabledInvestmentsName => 'निवेश और पोर्टफोलियो';

  @override
  String get mainDisabledSuggestionsName => 'स्मार्ट सुझाव';

  @override
  String get dashboardBalanceIncludedEmpty =>
      'कुल शेष राशि में शामिल खाते (नकद, कार्ड, UPI)';

  @override
  String dashboardBalanceIncludedAccounts(String accounts) {
    return 'कुल शेष राशि में शामिल: $accounts';
  }

  @override
  String dashboardActiveAccounts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सक्रिय खाते',
      one: '$count सक्रिय खाता',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeekdayMondayShort => 'सोम';

  @override
  String get dashboardWeekdayTuesdayShort => 'मंगल';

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
      'केवल नकद + कार्ड + UPI • निवेश अलग ट्रैक होते हैं';

  @override
  String get dashboardShortcutFoodMess => 'खाना / मेस';

  @override
  String get dashboardShortcutInvestments => 'निवेश';

  @override
  String get dashboardShortcutEmergency => 'आपातकालीन खर्च';

  @override
  String get dashboardShortcutPocketMoney => 'जेब खर्च';

  @override
  String get dashboardShortcutImportFile => 'फ़ाइल इम्पोर्ट';

  @override
  String get dashboardCustomCategory => 'कस्टम श्रेणी';

  @override
  String get dashboardAddShortcutTitle => 'शॉर्टकट जोड़ें';

  @override
  String get dashboardNewShortcutTitle => 'नया शॉर्टकट';

  @override
  String get dashboardEditShortcutTitle => 'शॉर्टकट संपादित करें';

  @override
  String get dashboardShortcutName => 'नाम';

  @override
  String get dashboardTransactionCategory => 'लेन-देन की श्रेणी';

  @override
  String get dashboardShortcutIcon => 'आइकन';

  @override
  String get dashboardRenameShortcutTooltip => 'नाम या आइकन बदलें';

  @override
  String get dashboardDeleteShortcutTooltip => 'शॉर्टकट हटाएँ';

  @override
  String get dashboardShortcutRefundInterest => 'रिफ़ंड और ब्याज';

  @override
  String get dashboardShortcutStatements => 'CSV, Excel और PDF स्टेटमेंट';

  @override
  String get dashboardShortcutAppAction => 'ऐप कार्रवाई';

  @override
  String get dashboardSavingsLabel => 'बचत';

  @override
  String get dashboardSafeToSpendToday => 'आज खर्च करने के लिए सुरक्षित';

  @override
  String get dashboardBudgetStartsLater => 'बजट बाद में शुरू होगा';

  @override
  String get dashboardBudgetEnded => 'बजट अवधि समाप्त';

  @override
  String dashboardSpentOf(String spent, String limit) {
    return '$limit में से $spent खर्च';
  }

  @override
  String get dashboardOverBudgetLimit => 'इस सीमा से अधिक';

  @override
  String get dashboardBudgetRemaining => 'इस बजट में बाकी';

  @override
  String get dashboardSetSavingsGoal => 'बचत का लक्ष्य तय करें';

  @override
  String get dashboardEditSavingsGoal => 'लक्ष्य संपादित करें';

  @override
  String get dashboardSavingsGoalPurpose => 'आप किसके लिए बचत कर रहे हैं?';

  @override
  String get dashboardSavingsGoalExample => 'यात्रा, लैपटॉप, हॉस्टल जमा…';

  @override
  String get dashboardGoalAmount => 'लक्ष्य राशि';

  @override
  String get dashboardSavedSoFar => 'अब तक बचत';

  @override
  String get dashboardGoalValidation =>
      'लक्ष्य का नाम और सही राशियाँ दर्ज करें।';

  @override
  String get dashboardSaveGoal => 'लक्ष्य सहेजें';

  @override
  String get dashboardStreakTitle => 'लेन-देन दर्ज करने की स्ट्रीक';

  @override
  String get dashboardStreakAlreadyLogged =>
      'आज का लेन-देन पहले ही दर्ज किया है!';

  @override
  String get dashboardStreakLogToday =>
      'लगातार प्रगति बनाए रखने के लिए आज लेन-देन दर्ज करें।';

  @override
  String get dashboardStreakCurrent => 'मौजूदा';

  @override
  String dashboardStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# दिन',
      one: '# दिन',
    );
    return '$_temp0';
  }

  @override
  String get dashboardStreakBest => 'सर्वश्रेष्ठ';

  @override
  String get dashboardStreakToday => 'आज';

  @override
  String get dashboardStreakLogged => 'दर्ज';

  @override
  String get dashboardStreakPending => 'बाकी';

  @override
  String get dashboardStartStreak => 'स्ट्रीक शुरू करें';

  @override
  String get dashboardStreakTooltip => 'लेन-देन दर्ज करने की स्ट्रीक देखें';

  @override
  String dashboardStreakPill(int count) {
    return '$count दिन की स्ट्रीक';
  }

  @override
  String dashboardTopCategory(String category) {
    return 'इस सप्ताह सबसे अधिक खर्च $category पर हुआ।';
  }

  @override
  String get accountsManagerRecalculated =>
      'लेजर के आधार पर खातों की शेष राशि फिर से गिनी गई।';

  @override
  String accountsManagerRecalculateFailed(String error) {
    return 'खातों की शेष राशि फिर से नहीं गिनी जा सकी: $error';
  }

  @override
  String get accountsManagerAddTitle => 'खाता / कार्ड जोड़ें';

  @override
  String get accountsManagerRenameTitle => 'खाते / कार्ड का नाम बदलें';

  @override
  String get accountsManagerSensitiveInfoNotice =>
      'सरल नाम रखें (जैसे कार्ड 1, कार्ड 2, खाता 1)। कार्ड नंबर, PIN या CVV जैसी संवेदनशील जानकारी कभी न डालें।';

  @override
  String get accountsManagerFriendlyName => 'पहचानने योग्य नाम';

  @override
  String get accountsManagerNameHint => 'जैसे कार्ड 2, HDFC बैंक, नकद वॉलेट';

  @override
  String get accountsManagerAccountType => 'खाते का प्रकार';

  @override
  String get accountsManagerOpeningBalance => 'शुरुआती शेष राशि (₹)';

  @override
  String get accountsManagerInvalidName => 'खाते या कार्ड का नाम दर्ज करें।';

  @override
  String accountsManagerRemoveFailed(String error) {
    return 'खाता हटाया नहीं जा सका: $error';
  }

  @override
  String get accountsManagerKeepOneAccount =>
      'कम से कम एक सक्रिय मनी खाता रखना ज़रूरी है।';

  @override
  String get accountsManagerAddNew => 'नया जोड़ें';

  @override
  String get accountsManagerCloseTooltip => 'खाता प्रबंधक बंद करें';

  @override
  String accountsManagerTotalBalance(
    int count,
    String amount,
    String currency,
  ) {
    return '$count खातों में कुल शेष राशि: $amount ($currency)';
  }

  @override
  String get accountsManagerRecalculate => 'फिर से गणना करें';

  @override
  String get accountsManagerEmpty =>
      'अभी कोई खाता नहीं है। शुरू करने के लिए खाता या कार्ड जोड़ें।';

  @override
  String get accountsManagerRenameTooltip => 'नाम बदलें';

  @override
  String accountsManagerDeleted(String name) {
    return '“$name” हटाया गया';
  }

  @override
  String get navHome => 'होम';

  @override
  String get navTransactions => 'लेन-देन';

  @override
  String get navAnalysis => 'विश्लेषण';

  @override
  String get navInvestment => 'निवेश';

  @override
  String get navSuggestions => 'सुझाव';

  @override
  String get navMore => 'अधिक';

  @override
  String get navNews => 'समाचार';

  @override
  String get totalBalanceLabel => 'कुल शेष राशि';

  @override
  String get balanceSubtitle => 'केवल नकद + कार्ड + UPI';

  @override
  String get lendingTitle => 'उधार देना / लेना';

  @override
  String get tabLentBorrowed => 'दिया / लिया';

  @override
  String get tabLoanCalculator => 'लोन कैलकुलेटर';

  @override
  String get tabPortfolio => 'पोर्टफोलियो';

  @override
  String get tabMarketWatch => 'मार्केट वॉच';

  @override
  String get tabAnalyticalGraphs => 'ग्राफ';

  @override
  String get importCasPdf => 'CAS PDF इम्पोर्ट करें (CAMS / KFintech)';

  @override
  String get exportDataTitle => 'डेटा और रिपोर्ट एक्सपोर्ट';

  @override
  String get smartRulesTitle => 'स्मार्ट नियम और AI इंजन';

  @override
  String get householdTitle => 'परिवार और ग्रुप विभाजन';

  @override
  String get languageTitle => 'भाषा';

  @override
  String get permissionsTitle => 'अनुमतियाँ';

  @override
  String get allow => 'अनुमति दें';

  @override
  String get dontAskAgain => 'दोबारा न पूछें';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get save => 'सहेजें';

  @override
  String get add => 'जोड़ें';

  @override
  String get settle => 'निपटान करें';

  @override
  String get close => 'बंद करें';

  @override
  String get done => 'हो गया';

  @override
  String get confirm => 'पुष्टि करें';

  @override
  String get delete => 'हटाएँ';

  @override
  String get edit => 'संपादित करें';

  @override
  String get refresh => 'रीफ़्रेश करें';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get loading => 'लोड हो रहा है…';

  @override
  String get noAdsLoanNotice =>
      'केवल लोकल ट्रैकर। कोई लोन विज्ञापन या BNPL प्रचार नहीं।';

  @override
  String get addTransaction => 'लेन-देन जोड़ें';

  @override
  String get addIncome => 'आय जोड़ें';

  @override
  String get addExpense => 'खर्च जोड़ें';

  @override
  String get transfer => 'ट्रांसफ़र';

  @override
  String get helpAndFeedback => 'सहायता और फ़ीडबैक';

  @override
  String get helpAndFeedbackSubtitle =>
      'फ़ीडबैक, फ़ीचर अनुरोध भेजें या सहायता टिकट खोलें';

  @override
  String get chooseLanguage => 'भाषा चुनें';

  @override
  String get languageAppliesImmediately =>
      'बदलाव पूरे ऐप में तुरंत लागू होते हैं।';

  @override
  String get moreSubtitle =>
      'MyMoney के हर टूल, ऑफ़र और सेटिंग के लिए व्यवस्थित शॉर्टकट।';

  @override
  String get moreFooter => 'MyMoney • केवल शैक्षिक उद्देश्य के लिए';

  @override
  String get sectionAccountQuickSettings => 'खाता और त्वरित सेटिंग्स';

  @override
  String get sectionAiPlanning => 'AI और योजना';

  @override
  String get sectionOffersPerks => 'ऑफ़र और लाभ';

  @override
  String get sectionToolsTrackers => 'टूल और ट्रैकर्स';

  @override
  String get sectionAccountData => 'खाता और डेटा';

  @override
  String get languageListSubtitle => 'English, हिन्दी (Hindi), मराठी (Marathi)';

  @override
  String get accountSecurityTitle => 'खाता और सुरक्षा';

  @override
  String get accountSecuritySubtitle =>
      'प्रोफ़ाइल, पासकी / बायोमेट्रिक लॉक और खाता स्विचिंग';

  @override
  String get accountSecuritySubtitleUser => 'पासकी / बायोमेट्रिक लॉक और 2FA';

  @override
  String get aiAssistantTitle => 'AI फ़ाइनेंस असिस्टेंट';

  @override
  String get aiAssistantSubtitle =>
      'आपके रिकॉर्ड पर आधारित रीयल-टाइम स्ट्रीमिंग उत्तर';

  @override
  String get suggestionsGrowTitle => 'सुझाव / धन बढ़ाएँ';

  @override
  String get suggestionsGrowSubtitle =>
      'व्यक्तिगत बचत विचार, आवंटन प्लानर और निवेश गाइड';

  @override
  String get financeNewsTitle => 'फ़ाइनेंस समाचार';

  @override
  String get financeNewsSubtitle =>
      'भारतीय बाज़ार, नीति अपडेट और धोखाधड़ी अलर्ट';

  @override
  String get cardOffersTitle => 'कार्ड ऑफ़र और पॉइंट्स';

  @override
  String get cardOffersSubtitle =>
      'छूट, लाउंज एक्सेस और रिवॉर्ड रिडेम्पशन ऑप्टिमाइज़र';

  @override
  String get studentOffersTitle => 'छात्र ऑफ़र';

  @override
  String get studentOffersSubtitle =>
      'सॉफ़्टवेयर, AI टूल्स और क्लाउड पर 79+ चुनिंदा छूट';

  @override
  String get budgetPlannerTitle => 'बजट प्लानर';

  @override
  String get budgetPlannerSubtitle => 'खर्च सीमा और आपातकाल-मुक्त ट्रैकिंग';

  @override
  String get lendingSubtitle => 'उधार रिकॉर्ड, कस्टम रिमाइंडर और लोन कैलकुलेटर';

  @override
  String get householdSubtitle =>
      'साझा पारिवारिक बजट और असीमित मुफ़्त बिल विभाजन';

  @override
  String get smartRulesSubtitle =>
      'UPI सफ़ाई, स्मार्ट मिलान नियम और बैच सॉर्टिंग';

  @override
  String get smartCalculatorTitle => 'स्मार्ट कैलकुलेटर और FX';

  @override
  String get smartCalculatorSubtitle =>
      'सामान्य/वैज्ञानिक, लाइव मुद्रा दरें, EMI, लोन, SIP, GST और विभाजन';

  @override
  String get billScanTitle => 'बिल स्कैन';

  @override
  String get billScanSubtitle => 'रसीद स्कैन करके खर्च भरें और कॉइन कमाएँ';

  @override
  String get coinsWalletTitle => 'कॉइन्स वॉलेट';

  @override
  String get coinsWalletSubtitle =>
      'अर्जित रिवॉर्ड, स्कैन स्ट्रीक और इतिहास देखें';

  @override
  String get refundsTitle => 'डुप्लिकेट शुल्क और रिफ़ंड';

  @override
  String get refundsSubtitle =>
      'डुप्लिकेट डेबिट, रोके गए दिन और अवसर ब्याज ट्रैक करें';

  @override
  String get autopayTitle => 'ऑटोपे रिमाइंडर';

  @override
  String get autopaySubtitle =>
      'आवर्ती डेबिट और न्यूनतम शेष अलर्ट प्रबंधित करें';

  @override
  String get liveMarketsTitle => 'लाइव मार्केट्स';

  @override
  String get liveMarketsSubtitle =>
      'सोना, चाँदी, तांबा बेंचमार्क, स्क्रैप और शेयर चार्ट';

  @override
  String get emergencyPaymentsTitle => 'आपातकालीन भुगतान';

  @override
  String get emergencyPaymentsSubtitle => 'अनिवार्य कारण के साथ तत्काल खर्च';

  @override
  String get calendarViewTitle => 'कैलेंडर दृश्य';

  @override
  String get calendarViewSubtitle => 'दैनिक शुद्ध गतिविधि और नकदी प्रवाह देखें';

  @override
  String get cardsAccountsTitle => 'कार्ड और खाते';

  @override
  String get cardsAccountsSubtitle => 'नामित नकद, कार्ड और बैंक/UPI खाते';

  @override
  String get importExportTitle => 'इम्पोर्ट';

  @override
  String get importExportSubtitle =>
      'CSV, Excel (.xlsx) या PDF स्टेटमेंट स्मार्ट-सॉर्ट करें';

  @override
  String get exportDataSubtitle =>
      'कस्टम PDF चार्ट, Excel (.xlsx), CSV और बैकअप फ़ाइल';

  @override
  String get permissionsSubtitle =>
      'सूचनाएँ, कैमरा, स्थान और डिवाइस एक्सेस की समीक्षा करें';

  @override
  String get smsAutoDetectTitle => 'SMS और ऐप ऑटो-डिटेक्ट';

  @override
  String get smsAutoDetectSubtitle =>
      'Android SMS/नोटिफ़िकेशन लिसनर कॉन्फ़िगर करें';

  @override
  String get widgetsQuickAccessTitle => 'विजेट्स और त्वरित पहुँच';

  @override
  String get widgetsQuickAccessSubtitle =>
      'होम स्क्रीन विजेट, थीम, बैकग्राउंड और शॉर्टकट';

  @override
  String get trashRecoveryTitle => 'ट्रैश और रिकवरी';

  @override
  String get trashRecoverySubtitle =>
      'हटाए गए रिकॉर्ड पुनर्स्थापित करें या स्थायी रूप से मिटाएँ';

  @override
  String get appearanceThemesTitle => 'दिखावट और थीम';

  @override
  String get appearanceThemesSubtitle =>
      'लाइट, डार्क, सिस्टम मोड और कस्टम पैलेट';

  @override
  String get legalRiskTitle => 'कानूनी और जोखिम प्रकटीकरण';

  @override
  String get legalRiskSubtitle => 'बीटा सूचना, वित्तीय जोखिम जानकारी और शर्तें';

  @override
  String get exitAppTitle => 'MyMoney से बाहर निकलें';

  @override
  String get exitAppSubtitle =>
      'ऐप सुरक्षित रूप से बंद करें (डेटा लोकल रहता है)';

  @override
  String get appLockTitle => 'MyMoney लॉक है';

  @override
  String get appLockSubtitle =>
      'जारी रखने के लिए Face ID, Touch ID, फ़िंगरप्रिंट या पासकी से सत्यापित करें।';

  @override
  String get appLockVerifying => 'सत्यापित हो रहा है…';

  @override
  String get appLockUnlockWithPin => 'PIN से अनलॉक करें';

  @override
  String get appLockUnlockBiometrics => 'बायोमेट्रिक्स / पासकी से अनलॉक करें';

  @override
  String get appLockUsePin => 'बैकअप PIN उपयोग करें';

  @override
  String get appLockSignInPassword => 'पासवर्ड से साइन इन करें';

  @override
  String get cashLabel => 'नकद';

  @override
  String get cardLabel => 'कार्ड';

  @override
  String get upiLabel => 'UPI';

  @override
  String get incomeLabel => 'आय';

  @override
  String get expenseLabel => 'खर्च';

  @override
  String get monthlyIncome => 'मासिक आय';

  @override
  String get monthlyExpense => 'मासिक खर्च';

  @override
  String get netSavings => 'शुद्ध बचत';

  @override
  String get recentTransactions => 'हाल के लेन-देन';

  @override
  String get seeAll => 'सभी देखें';

  @override
  String get noTransactionsYet => 'अभी कोई लेन-देन नहीं है';

  @override
  String get searchHint => 'लेन-देन, श्रेणियाँ खोजें…';

  @override
  String get filterAll => 'सभी';

  @override
  String get filterIncome => 'आय';

  @override
  String get filterExpense => 'खर्च';

  @override
  String get filterTransfer => 'ट्रांसफ़र';

  @override
  String get spendingBreakdown => 'खर्च का विवरण';

  @override
  String get incomeVsExpense => 'आय बनाम खर्च';

  @override
  String get monthlyTrend => 'मासिक रुझान';

  @override
  String get totalLent => 'कुल दिया गया';

  @override
  String get totalBorrowed => 'कुल लिया गया';

  @override
  String get indicatorsLabel => 'इंडिकेटर्स';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get goodDayGreeting => 'शुभ दिन! 👋';

  @override
  String get financialOverviewSubtitle => 'यह रहा आपका वित्तीय अवलोकन।';

  @override
  String get totalBalanceUpper => 'कुल शेष राशि';

  @override
  String get quickAddTitle => 'त्वरित जोड़ें';

  @override
  String get manageQuickAdd => 'त्वरित जोड़ें प्रबंधित करें';

  @override
  String get monthlyExpensesTitle => 'मासिक खर्च';

  @override
  String get monthlySavingsTitle => 'मासिक बचत';

  @override
  String get monthlySavingsSubtitle => 'चालू माह का शुद्ध नकदी प्रवाह';

  @override
  String get overallSavingsTitle => 'कुल बचत';

  @override
  String get overallSavingsSubtitle => 'अब तक का संचयी योग';

  @override
  String get investedAmountSeparateTitle => 'निवेश राशि (बचत से अलग)';

  @override
  String get investedAmountSeparateSubtitle =>
      'सक्रिय होल्डिंग्स में शुद्ध मूलधन';

  @override
  String get monthlyIncomeVsExpensesTitle => 'मासिक आय बनाम खर्च';

  @override
  String get monthlyExpensesInclBuy => 'मासिक खर्च (खरीद सहित)';

  @override
  String get scanBillLabel => 'बिल स्कैन';

  @override
  String get searchTransactionsLongHint =>
      'शीर्षक, श्रेणी, कार्ड या राशि से लेन-देन खोजें...';

  @override
  String get noTransactionsFilterEmpty =>
      'सक्रिय फ़िल्टर से कोई लेन-देन मेल नहीं खाता।';

  @override
  String get listViewLabel => 'सूची';

  @override
  String get calendarViewLabel => 'कैलेंडर';

  @override
  String get analyticsTitle => 'एनालिटिक्स';

  @override
  String get budgetsTitle => 'बजट';

  @override
  String get emergencyTitle => 'आपातकाल';

  @override
  String get refundsShortTitle => 'रिफ़ंड';

  @override
  String get autopayShortTitle => 'ऑटोपे';

  @override
  String get transferBetweenAccountsTooltip => 'खातों के बीच ट्रांसफ़र';

  @override
  String get cashflowPortfolioMix => 'नकदी प्रवाह और पोर्टफोलियो मिश्रण';

  @override
  String get investedLabel => 'निवेशित';

  @override
  String get mixLabel => 'मिश्रण';

  @override
  String get budgetCreateMonthlyLimit =>
      'मासिक सीमा बनाएँ (आपातकाल को छोड़कर)।';

  @override
  String get myAccountsAndCards => 'मेरे खाते और कार्ड';

  @override
  String get manageLabel => 'प्रबंधित करें';

  @override
  String get searchInvestmentsHint =>
      'निवेश खोजें (सोना, चाँदी, शेयर, म्यूचुअल फ़ंड)...';

  @override
  String get totalInvestedUpper => 'कुल निवेश';

  @override
  String activeHoldingsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सक्रिय होल्डिंग्स',
      one: '1 सक्रिय होल्डिंग',
    );
    return '$_temp0';
  }

  @override
  String get currentMarketValueWaiting =>
      'वर्तमान बाज़ार मूल्य: समर्थित भाव की प्रतीक्षा में';

  @override
  String currentMarketValuePriced(String value) {
    return 'वर्तमान बाज़ार मूल्य (मूल्यित होल्डिंग्स): $value';
  }

  @override
  String get buyLabel => 'खरीदें';

  @override
  String get sellLabel => 'बेचें';

  @override
  String get myHoldingsTitle => 'मेरी होल्डिंग्स';

  @override
  String assetsCountLabel(int count) {
    return '$count परिसंपत्तियाँ';
  }

  @override
  String get casHoldingsTitle => 'म्यूचुअल फ़ंड / CAS होल्डिंग्स';

  @override
  String get importCasLabel => 'CAS इम्पोर्ट करें';

  @override
  String get casSeparateSubtitle => 'नकद + कार्ड + UPI कुल शेष राशि से अलग';

  @override
  String get casDescriptionText =>
      'फ़ोलियो, यूनिट्स, NAV, निवेशित बनाम वर्तमान मूल्य और स्वचालित XIRR को लोकल स्तर पर निकालने के लिए CAMS / KFintech CAS PDF इम्पोर्ट करें।';

  @override
  String get viewAll => 'सभी देखें';

  @override
  String get noTransactionsRecordedHint =>
      'अभी तक कोई लेन-देन दर्ज नहीं किया गया है। ऊपर क्विक एक्शन से जोड़ें।';

  @override
  String get savingsGoalTitle => 'बचत लक्ष्य';

  @override
  String get setOneLabel => 'लक्ष्य सेट करें';

  @override
  String get savingsGoalEmptyHint =>
      'जिस चीज़ की आप परवाह करते हैं उसे चुनें और अपनी गति से प्रगति ट्रैक करें।';

  @override
  String get weeklySummaryTitle => 'आपका सप्ताह, सरल सारांश';

  @override
  String get weeklySummaryEmptyHint =>
      'इस सप्ताह अभी तक कोई खर्च दर्ज नहीं हुआ है। उपयोगी सारांश देखने के लिए प्रविष्टियाँ जोड़ें।';

  @override
  String get scopeMonthly => 'मासिक';

  @override
  String get scope3M => '3 माह';

  @override
  String get scope6M => '6 माह';

  @override
  String get scopeOverall => 'कुल';

  @override
  String get customizeLabel => 'कस्टमाइज़';

  @override
  String barGraphIncomeVsExpenses(String granularity) {
    return 'बार ग्राफ़ • $granularity आय बनाम खर्च';
  }

  @override
  String get barGraphLegend => 'हरा = आय • कोरल = खर्च';

  @override
  String get barGraphLegendAvg => 'हरा = आय • कोरल = खर्च • डैश्ड = औसत खर्च';

  @override
  String get emptyBarGraphHint => 'बार ग्राफ़ देखने के लिए लेन-देन जोड़ें।';

  @override
  String get lineGraphSavingsTrend => 'लाइन ग्राफ़ • कुल बचत रुझान';

  @override
  String get lineGraphCumulativeSubtitle =>
      'समय के साथ संचयी शुद्ध बचत की प्रगति';

  @override
  String lineGraphPerPeriodSubtitle(String granularity) {
    return 'प्रति $granularity अवधि शुद्ध नकदी प्रवाह';
  }

  @override
  String get cumulativeLabel => 'संचयी';

  @override
  String get perPeriodLabel => 'प्रति अवधि';

  @override
  String get emptyLineGraphHint => 'लाइन ग्राफ़ देखने के लिए लेन-देन जोड़ें।';

  @override
  String pieChartExpenseDistribution(String scope) {
    return 'पाई चार्ट • खर्च वितरण ($scope)';
  }

  @override
  String pieChartOutflowTypes(String scope) {
    return 'पाई चार्ट • निकासी के प्रकार ($scope)';
  }

  @override
  String pieChartIncomeSources(String scope) {
    return 'पाई चार्ट • आय के स्रोत ($scope)';
  }

  @override
  String get pieChartSubtitle =>
      'ज़ूम या हिस्सा व औसत देखने के लिए स्लाइस पर पिंच/स्क्रॉल/टैप करें';

  @override
  String get categoriesTab => 'श्रेणियाँ';

  @override
  String get channelsTab => 'माध्यम';

  @override
  String get noIncomePeriod => 'इस अवधि में कोई आय दर्ज नहीं है।';

  @override
  String get noExpensesPeriod => 'इस अवधि में कोई खर्च दर्ज नहीं है।';

  @override
  String get goldPurityComparisonTitle =>
      'सोना शुद्धता तुलना (100 पर अनुक्रमित)';

  @override
  String get candlesLabel => 'कैंडल्स';

  @override
  String get lineLabel => 'लाइन';

  @override
  String get zoomOutTooltip => 'ज़ूम आउट';

  @override
  String get zoomInTooltip => 'ज़ूम इन';

  @override
  String get resetZoomTooltip => 'ज़ूम रीसेट करने के लिए टैप करें (1.0x)';

  @override
  String get defaultZoomTooltip => 'डिफ़ॉल्ट ज़ूम (1.0x)';

  @override
  String get quickLogTitle => 'क्विक लॉग';

  @override
  String get quickLogSubtitle => 'तुरंत सहेजें — लॉगिन की ज़रूरत नहीं';

  @override
  String get quickLogAmountHint => 'राशि दर्ज करें';

  @override
  String get quickLogInvalidAmount => 'कृपया सही राशि दर्ज करें।';

  @override
  String get quickLogNoteHint => 'नोट या श्रेणी (वैकल्पिक)';

  @override
  String get quickLogSaved => 'लोकल रूप से सहेजा गया! अपने आप सिंक होगा।';

  @override
  String get investedCapitalTitle => 'निवेशित पूंजी (अलग पोर्टफ़ोलियो)';

  @override
  String get openPortfolioHint => 'पोर्टफ़ोलियो खोलें →';

  @override
  String get splashTagline => 'पैसा, साफ़ और सरल';

  @override
  String get splashHeadline => 'हर रुपये का\nसही हिसाब रखें।';

  @override
  String get splashBody =>
      'हर रुपये को ट्रैक करें, बेहतर योजना बनाएं और अपने पैसों पर पूरा नियंत्रण रखें — एक शांत, स्पष्ट जगह पर।';

  @override
  String get splashFeature1 => 'जानें आज आपने कितना खर्च किया';

  @override
  String get splashFeature2 => 'ज़रूरी चीज़ों के लिए जगह बनाएं';

  @override
  String get splashGetStarted => 'शुरू करें';

  @override
  String get splashPreparing => 'आपका स्थान तैयार हो रहा है';

  @override
  String get splashSignInPrompt => 'पहले से खाता है? साइन इन करें';

  @override
  String get emergencySpendingTitle => 'आपातकालीन खर्च';

  @override
  String get emergencySpendingSubtitle =>
      'कारण के साथ ज़रूरी खर्च — नियमित बजट से पूरी तरह अलग।';

  @override
  String get addEmergencyBtn => 'आपातकाल जोड़ें';

  @override
  String get noEmergencyPayments => 'अभी तक कोई आपातकालीन भुगतान नहीं है।';

  @override
  String get noEmergencyPaymentsHint =>
      'अनिवार्य कारण के साथ ज़रूरी भुगतान दर्ज करने के लिए आपातकाल जोड़ें का उपयोग करें।';

  @override
  String get trashTitle => 'ट्रैश';

  @override
  String get automaticDeletionTitle => 'स्वचालित हटाना';

  @override
  String get automaticDeletionHint =>
      'चयनित अवधि के बाद हटाए गए आइटम स्थायी रूप से हटा दिए जाते हैं।';

  @override
  String get restoreLabel => 'पुनर्स्थापित करें';

  @override
  String get deletePermanentlyLabel => 'स्थायी रूप से हटाएं';

  @override
  String get restoreSelectedLabel => 'चयनित पुनर्स्थापित करें';

  @override
  String get deleteSelectedPermanentlyLabel => 'चयनित स्थायी रूप से हटाएं';

  @override
  String get cancelSelectionLabel => 'चयन रद्द करें';

  @override
  String get selectLabel => 'चुनें';

  @override
  String get applyLabel => 'लागू करें';

  @override
  String get resetAllLabel => 'सभी रीसेट करें';

  @override
  String get filterTransactionsTitle => 'लेन-देन फ़िल्टर करें';

  @override
  String get transactionTypeLabel => 'लेन-देन प्रकार';

  @override
  String get cardAccountLabel => 'कार्ड / खाता';

  @override
  String get allAccountsCards => 'सभी खाते और कार्ड';

  @override
  String get paymentModeLabel => 'भुगतान माध्यम';

  @override
  String get amountFilterLabel => 'राशि फ़िल्टर';

  @override
  String get anyLabel => 'कोई भी';

  @override
  String get categoryLabel => 'श्रेणी';

  @override
  String get allCategoriesLabel => 'सभी श्रेणियाँ';

  @override
  String get dateRangeLabel => 'तिथि सीमा';

  @override
  String get clearDatesLabel => 'तिथियाँ साफ़ करें';

  @override
  String get minExceedsMaxError =>
      'न्यूनतम राशि अधिकतम राशि से अधिक नहीं हो सकती।';

  @override
  String get couldNotLoadTransactions => 'लेन-देन लोड नहीं हो सके।';

  @override
  String get planYourSpendingTitle => 'अपने खर्च की योजना बनाएं';

  @override
  String get planYourSpendingSubtitle =>
      'कुल और श्रेणी सीमाएं ट्रैक करें। आपातकालीन भुगतान इसमें शामिल नहीं हैं।';

  @override
  String get addBudgetBtn => 'बजट जोड़ें';

  @override
  String get noBudgetsYet => 'अभी तक कोई बजट नहीं बनाया गया';

  @override
  String get noBudgetsYetHint =>
      'अपनी पहली खर्च सीमा सेट करने के लिए बजट जोड़ें पर टैप करें।';

  @override
  String get budgetLabel => 'बजट';

  @override
  String get budgetAnalyticsTitle => 'बजट विश्लेषण';

  @override
  String get totalEligibleSpending => 'कुल पात्र खर्च';

  @override
  String get categoryWiseSpending => 'श्रेणी-वार खर्च';

  @override
  String get noEligibleSpendingPeriod =>
      'इस अवधि में कोई पात्र खर्च दर्ज नहीं हुआ।';

  @override
  String get overallBudgetLabel => 'कुल बजट';

  @override
  String get customizeVisualAnalytics => 'विज़ुअल विश्लेषण कस्टमाइज़ करें';

  @override
  String get timeGranularityLabel => 'समय अवधि (बार और लाइन)';

  @override
  String get histogramBracketsLabel => 'हिस्टोग्राम समूह';

  @override
  String get visibleChartsLabel => 'दिखने वाले चार्ट';

  @override
  String get chartBarLabel => 'बार ग्राफ़ • आय बनाम खर्च';

  @override
  String get chartLineLabel => 'लाइन ग्राफ़ • बचत रुझान';

  @override
  String get chartPieLabel => 'पाई चार्ट • खर्च वितरण';

  @override
  String get chartHistogramLabel => 'हिस्टोग्राम • खर्च राशि वितरण';

  @override
  String get chartWeekdayLabel => 'सप्ताह के दिन खर्च पैटर्न';

  @override
  String get donutStyleLabel => 'डोनट शैली (बंद = भरा पाई)';

  @override
  String get showDashedAvgLabel => 'डैश्ड औसत रेखा दिखाएं';

  @override
  String get areaShadingLabel => 'बचत रेखा के नीचे शेडिंग';

  @override
  String get includeInvBuyLabel => 'निवेश ख़रीद निकासी शामिल करें';

  @override
  String get includeEmergencyLabel => 'आपातकालीन खर्च शामिल करें';

  @override
  String get visualAnalyticsTitle => 'विज़ुअल विश्लेषण';

  @override
  String get accountTitle => 'खाता';

  @override
  String get noActiveAccountSignedIn => 'कोई सक्रिय खाता साइन इन नहीं है।';

  @override
  String get editProfileLabel => 'प्रोफ़ाइल संपादित करें';

  @override
  String get personalProfileUpper => 'व्यक्तिगत प्रोफ़ाइल';

  @override
  String get authenticatorAppLabel => 'ऑथेंटिकेटर ऐप';

  @override
  String get appLockPasskeyLabel => 'ऐप लॉक / पासकी';

  @override
  String get changePasswordLabel => 'पासवर्ड बदलें';

  @override
  String get changePasswordSubtitle =>
      'वर्तमान पासवर्ड सत्यापित करें और नया चुनें';

  @override
  String get switchAccountUpper => 'साइन-इन खाता बदलें';

  @override
  String get activeLabel => 'सक्रिय';

  @override
  String get cloudSyncTitle => 'क्लाउड सिंक';

  @override
  String get autoSyncWhenOnline => 'ऑनलाइन होने पर ऑटो-सिंक';

  @override
  String get syncProfileSettingsLabel => 'प्रोफ़ाइल सेटिंग्स सिंक करें';

  @override
  String get syncProfileSettingsSubtitle =>
      'साइन-इन डिवाइस पर प्राथमिकताएं साझा करें';

  @override
  String get settingsFeaturesUpper => 'सेटिंग्स · सुविधाएं';

  @override
  String get financeNewsFeedLabel => 'वित्त समाचार फ़ीड';

  @override
  String get financeNewsFeedSubtitle =>
      'भारतीय वित्त सुर्खियाँ और सुरक्षा अलर्ट दिखाएं';

  @override
  String get syncWidgetDataNow => 'विजेट डेटा अभी सिंक करें';

  @override
  String get syncSnapshotNow => 'स्नैपशॉट अभी सिंक करें';

  @override
  String get autoSyncWidgetsTitle => 'विजेट ऑटो-सिंक';

  @override
  String get autoSyncWidgetsSubtitle =>
      'लेन-देन, बजट या भाव अपडेट होने पर स्नैपशॉट अपने आप भेजें।';

  @override
  String get lastSyncedLabel => 'पिछला सिंक';

  @override
  String get marketWatchSymbolsTitle => 'मार्केट वॉच विजेट प्रतीक';

  @override
  String get marketWatchSymbolsSubtitle =>
      'लाइव मार्केट रेट्स विजेट पर दिखाने के लिए 4 तक कैश्ड दरें चुनें।';

  @override
  String get quickActionDeepLinksTitle => 'क्विक-एक्शन डीप लिंक्स';

  @override
  String get quickActionDeepLinksSubtitle =>
      'किसी भी शॉर्टकट पर टैप कर देखें कि विजेट स्क्रीन कैसे खोलते हैं।';

  @override
  String get customizeAppearanceTitle => 'रूप-रंग कस्टमाइज़ करें';

  @override
  String get customizeMarketChart => 'मार्केट चार्ट कस्टमाइज़ करें';

  @override
  String get visibleZoomWindowBars => 'दृश्य ज़ूम विंडो (बार)';

  @override
  String get showVolumeBars => 'वॉल्यूम हिस्टोग्राम बार दिखाएं';

  @override
  String get showGridlinesGuides => 'ग्रिडलाइन और समय गाइड दिखाएं';

  @override
  String get hollowBullishCandles => 'खोखली बुलिश कैंडल्स';

  @override
  String get floatingOhlcvHud => 'फ़्लोटिंग OHLCV क्रॉसहेयर HUD';

  @override
  String get dashedAvgBaseline => 'डैश्ड औसत मूल्य रेखा (लाइन)';

  @override
  String get gradientAreaShading => 'ग्रेडिएंट एरिया शेडिंग (लाइन)';

  @override
  String get tradingIndicatorsTitle => 'ट्रेडिंग संकेतक';

  @override
  String get priceOverlaysLabel => 'मूल्य ओवरले';

  @override
  String get momentumOscillatorsLabel => 'मोमेंटम ऑसिलेटर';

  @override
  String get clearAllLabel => 'सभी साफ़ करें';

  @override
  String get marketChartsLiveCandles => 'मार्केट चार्ट और लाइव कैंडल्स';

  @override
  String get visibleGraphsSeries => 'दिखने वाले ग्राफ़ और श्रृंखला';

  @override
  String get addEtfLabel => 'ETF जोड़ें';

  @override
  String get selectStockLabel => 'शेयर चुनें';

  @override
  String get addStockLabel => 'शेयर जोड़ें';

  @override
  String get range1Day => '1 दिन';

  @override
  String get range30Days => '30 दिन';

  @override
  String get range90Days => '90 दिन';

  @override
  String get range6Months => '6 माह';

  @override
  String get range1Year => '1 वर्ष';

  @override
  String get rangeAllHistory => 'पूरा इतिहास';

  @override
  String get customWatchlistEmpty => 'आपकी कस्टम शेयर वॉचलिस्ट खाली है।';

  @override
  String get addFirstStock => 'अपना पहला शेयर जोड़ें';

  @override
  String get dailyBenchmarkNotice =>
      'दैनिक बेंचमार्क फ़ीड दैनिक निपटान दर प्रकाशित करती है (इंट्राडे O/H/L नहीं)।';

  @override
  String get monthlyAverageLabel => 'मासिक औसत';

  @override
  String get noMonthlyAveragesRange =>
      'इस अवधि के लिए कोई मासिक औसत उपलब्ध नहीं है।';

  @override
  String get notEnoughPriceRecords =>
      'बदलाव की गणना के लिए पर्याप्त मूल्य रिकॉर्ड नहीं हैं।';

  @override
  String get weeklyAverageLabel => 'साप्ताहिक औसत';

  @override
  String get noWeeklyAverages => 'कोई साप्ताहिक औसत उपलब्ध नहीं है।';

  @override
  String get priceDistributionHistogram => 'मूल्य वितरण (हिस्टोग्राम)';

  @override
  String get copperSyncingLabel => 'कॉपर: सिंक हो रहा है…';

  @override
  String get notEnoughAlignedHistory =>
      'तुलना के लिए पर्याप्त संरेखित इतिहास नहीं है।';

  @override
  String get notEnoughAlignedGoldPurity =>
      'पर्याप्त संरेखित सोना शुद्धता डेटा नहीं है।';

  @override
  String get chooseVisibleGraphsTooltip =>
      'दिखने वाले ग्राफ़ और श्रृंखला चुनें';

  @override
  String get refreshChartDataTooltip => 'चार्ट डेटा रीफ़्रेश करें';

  @override
  String get removeSelectedStockTooltip => 'चयनित शेयर हटाएं';

  @override
  String get chooseReportSections => 'रिपोर्ट अनुभाग चुनें';

  @override
  String get chooseReportSectionsHint =>
      'स्क्रीन पर दिखाने और PDF निर्यात में शामिल करने के लिए चार्ट व तालिकाएँ चुनें।';

  @override
  String get viewAnalysisLabel => 'विश्लेषण देखें';

  @override
  String get customizeChartsPdfReport => 'चार्ट और PDF रिपोर्ट कस्टमाइज़ करें';

  @override
  String get timePeriodGrouping => 'समय अवधि समूहन';

  @override
  String get topMerchantsLimit => 'शीर्ष मर्चेंट्स सीमा';

  @override
  String get donutRingStyleLabel => 'डोनट रिंग शैली (बंद = पूर्ण पाई)';

  @override
  String get showAxisGridlinesLabel => 'अक्ष ग्रिडलाइन और रुपये स्केल दिखाएं';

  @override
  String get showAvgBenchmarkLine => 'औसत बेंचमार्क रेखा दिखाएं';

  @override
  String get includeExecutiveInsights =>
      'कार्यकारी अंतर्दृष्टि बॉक्स शामिल करें';

  @override
  String get includeWeekdayChart => 'सप्ताह के दिन खर्च चार्ट शामिल करें';

  @override
  String get includeTop10Largest => 'शीर्ष 10 सबसे बड़े लेन-देन शामिल करें';

  @override
  String get exportDetailedPdfReport => 'विस्तृत PDF रिपोर्ट निर्यात करें';

  @override
  String get openPrintPdf => 'PDF खोलें / प्रिंट करें';

  @override
  String get savePdfFile => 'PDF फ़ाइल सहेजें';

  @override
  String get statementAnalysisStandalone => 'स्टेटमेंट विश्लेषण';

  @override
  String get exportAsPdf => 'PDF के रूप में निर्यात करें';

  @override
  String get readOnlyDbUntouched => 'केवल पढ़ें • DB अपरिवर्तित';

  @override
  String get noTransactionsToPlot => 'प्लॉट करने के लिए कोई लेन-देन नहीं।';

  @override
  String get noDataToPlot => 'प्लॉट करने के लिए कोई डेटा नहीं।';

  @override
  String get noDebitCategories => 'कोई डेबिट श्रेणी मौजूद नहीं।';

  @override
  String get noDataAvailable => 'कोई डेटा उपलब्ध नहीं।';

  @override
  String get noMerchantRows => 'कोई मर्चेंट पंक्ति उपलब्ध नहीं।';

  @override
  String get merchantCol => 'मर्चेंट';

  @override
  String get typeCol => 'प्रकार';

  @override
  String get txnsCol => 'लेन-देन';

  @override
  String get totalCol => 'कुल';

  @override
  String get dateCol => 'तिथि';

  @override
  String get titleCol => 'शीर्षक';

  @override
  String get amountCol => 'राशि';

  @override
  String get customizeChartsBinsTooltip => 'चार्ट और बिन कस्टमाइज़ करें';

  @override
  String get chooseReportSectionsTooltip => 'रिपोर्ट अनुभाग चुनें';

  @override
  String get enterValidPositiveAmount =>
      'कृपया एक मान्य धनात्मक राशि दर्ज करें।';

  @override
  String get chooseDifferentAccounts =>
      'ट्रांसफर के लिए दो अलग-अलग खाते या कार्ड चुनें।';

  @override
  String get transferHandlerUnavailable =>
      'खाता ट्रांसफर हैंडलर उपलब्ध नहीं है।';

  @override
  String get enterDescriptionError => 'कृपया विवरण दर्ज करें।';

  @override
  String get enterEmergencyReasonError =>
      'कृपया अनिवार्य आपातकालीन कारण दर्ज करें।';

  @override
  String get emergencyHandlerUnavailable => 'आपातकालीन हैंडलर उपलब्ध नहीं है।';

  @override
  String get createTwoAccountsTransfer =>
      'ट्रांसफर दर्ज करने के लिए कम से कम दो खाते या कार्ड बनाएं।';

  @override
  String get removeBillTooltip => 'बिल हटाएं';

  @override
  String get savedLabel => 'सहेजा गया';

  @override
  String get emergencyRequiredFieldsError =>
      'विवरण, मान्य राशि और आपातकालीन कारण दर्ज करें।';

  @override
  String get reviewLabel => 'समीक्षा करें';

  @override
  String get enterValidTransferAmount => 'मान्य ट्रांसफर राशि दर्ज करें।';

  @override
  String get selectDifferentAccountsError =>
      'ट्रांसफर के लिए दो अलग खाते चुनें।';

  @override
  String get closeAddTransactionTooltip => 'लेन-देन जोड़ना बंद करें';

  @override
  String get fromAccountCard => 'खाते / कार्ड से';

  @override
  String get swapAccountsTooltip => 'खाते बदलें';

  @override
  String get toAccountCard => 'खाते / कार्ड में';

  @override
  String get amountInrLabel => 'राशि (₹)';

  @override
  String get noteOptionalLabel => 'नोट (वैकल्पिक)';

  @override
  String get transferNoteHint => 'उदा. ATM निकासी, UPI टॉप-अप, कार्ड भुगतान';

  @override
  String get descriptionLabel => 'विवरण';

  @override
  String get txDescriptionHint => 'उदा. दोपहर का भोजन, वेतन, यात्रा';

  @override
  String get accountCardLabel => 'खाता / कार्ड';

  @override
  String get paymentChannelLabel => 'भुगतान माध्यम';

  @override
  String get emergencyReasonRequired => 'आपातकालीन कारण (अनिवार्य)';

  @override
  String get emergencyReasonHint => 'उदा. चिकित्सा जांच (नियमित बजट से अलग)';

  @override
  String get paymentDescriptionLabel => 'भुगतान विवरण';

  @override
  String get hospitalBillHint => 'उदा. अस्पताल का बिल';

  @override
  String get paymentMethodLabel => 'भुगतान विधि';

  @override
  String get whyEmergencyRequired => 'यह आपातकाल क्यों है? (अनिवार्य)';

  @override
  String get enterBriefReasonHint => 'संक्षिप्त कारण दर्ज करें';

  @override
  String get fromLabel => 'से';

  @override
  String get toLabel => 'तक';

  @override
  String get referenceInterestRateTitle => 'संदर्भ ब्याज दर (% वार्षिक)';

  @override
  String get saveRateLabel => 'दर सहेजें';

  @override
  String get refundReceivedQuestion => 'रिफ़ंड प्राप्त हुआ?';

  @override
  String get refundReceivedHint =>
      'वास्तविक रिफ़ंड तिथि और राशि दर्ज करने के लिए चालू करें';

  @override
  String get alsoRecordRefundAccount =>
      'वास्तविक रिफ़ंड को खाते में भी दर्ज करें';

  @override
  String get alsoRecordRefundHint =>
      'वैकल्पिक: खाता शेष अपडेट करने के लिए आय प्रविष्टि जोड़ता है';

  @override
  String get refundTrackerTitle => 'रिफ़ंड ट्रैकर';

  @override
  String get refundTrackerSubtitle =>
      'रुके हुए रिफ़ंड, रोके गए दिन, अवसर ब्याज और अंतर ट्रैक करें।';

  @override
  String get addRefundLabel => 'रिफ़ंड जोड़ें';

  @override
  String get fetchPublicRateLabel => 'सार्वजनिक दर लाएं';

  @override
  String get editRateLabel => 'दर संपादित करें';

  @override
  String get noRefundEntriesYet => 'अभी तक कोई रिफ़ंड प्रविष्टि नहीं';

  @override
  String get duplicateBadge => 'डुप्लिकेट';

  @override
  String get overdueBadge => 'अतिदेय';

  @override
  String get markReceivedLabel => 'प्राप्त चिह्नित करें';

  @override
  String get annualInterestRateLabel => 'वार्षिक ब्याज दर (%)';

  @override
  String get sourceMerchantBankLabel => 'स्रोत / मर्चेंट / बैंक';

  @override
  String get refundSourceHint => 'उदा. IRCTC, Amazon, HDFC UPI डबल डेबिट';

  @override
  String get reasonLabel => 'कारण';

  @override
  String get refundReasonHint =>
      'उदा. सर्वर टाइमआउट पर दोहरी कटौती / ऑर्डर रद्द';

  @override
  String get interestRatePaLabel => 'ब्याज दर (% वार्षिक)';

  @override
  String get dateMoneyBlockedLabel => 'पैसा कटने / रुकने की तिथि';

  @override
  String get dateReceivedLabel => 'प्राप्ति की तिथि';

  @override
  String get creditToAccountCard => 'खाते / कार्ड में जमा करें';

  @override
  String get notesReferenceIdOptional => 'नोट्स / संदर्भ आईडी (वैकल्पिक)';

  @override
  String get savedDeviceCloudUnavailable =>
      'इस डिवाइस पर सहेजा गया; क्लाउड सेटिंग्स सिंक उपलब्ध नहीं है।';

  @override
  String get couldNotUpdateNewsSettings =>
      'वित्त समाचार सेटिंग्स अपडेट नहीं हो सकीं।';

  @override
  String get cloudProfileSyncUnavailable =>
      'क्लाउड प्रोफ़ाइल सेटिंग्स अभी सिंक नहीं हो सकीं।';

  @override
  String get couldNotUpdateProfileSync =>
      'प्रोफ़ाइल सिंक सेटिंग्स अपडेट नहीं हो सकीं।';

  @override
  String get couldNotUpdateAutoSync => 'ऑटो-सिंक सेटिंग्स अपडेट नहीं हो सकीं।';

  @override
  String get helpLegalUpper => 'सहायता और कानूनी जानकारी';

  @override
  String get feedbackFeatureRequests => 'फ़ीडबैक और फ़ीचर अनुरोध';

  @override
  String get feedbackFeatureRequestsSubtitle => 'डेवलपर को निजी संदेश भेजें';

  @override
  String get termsRiskDisclosure => 'शर्तें और जोखिम प्रकटीकरण';

  @override
  String get termsRiskDisclosureSubtitle =>
      'बीटा सूचना, जोखिम और उपयोग की शर्तें';

  @override
  String get addAnotherAccount => 'एक और खाता जोड़ें';

  @override
  String get addAnotherAccountSubtitle =>
      'मौजूदा खाता जोड़ें या नई अलग प्रोफ़ाइल बनाएं';

  @override
  String get logOutLabel => 'लॉग आउट';

  @override
  String get logOutSubtitle =>
      'डिस्क पर आपका खाता वॉल्ट सुरक्षित रखते हुए साइन आउट करें';

  @override
  String get deleteAccountLabel => 'खाता हटाएं';

  @override
  String get deleteAccountSubtitle =>
      'यह प्रोफ़ाइल, क्रेडेंशियल और वॉल्ट फ़ोल्डर स्थायी रूप से हटाएं';

  @override
  String get couldNotDeleteAccount =>
      'यह खाता हटाया नहीं जा सका। कृपया पुनः प्रयास करें।';

  @override
  String get fullNameLabel => 'पूरा नाम';

  @override
  String get ageLabel => 'आयु';

  @override
  String get occupationLabel => 'व्यवसाय';

  @override
  String get emailIdLabel => 'ईमेल आईडी';

  @override
  String get goalNotesOptional => 'लक्ष्य / नोट्स (वैकल्पिक)';

  @override
  String get calcPositiveAmountFirst => 'पहले एक धनात्मक राशि की गणना करें।';

  @override
  String get labelCalculationTitle => 'गणना को लेबल करें';

  @override
  String get smartCalculatorLabel => 'स्मार्ट कैलकुलेटर';

  @override
  String get useInTransactionLabel => 'लेन-देन में उपयोग करें';

  @override
  String get liveCurrencyExchanger => 'लाइव मुद्रा परिवर्तक';

  @override
  String get favoriteCurrenciesLabel => 'पसंदीदा मुद्राएँ';

  @override
  String get addGstLabel => 'GST जोड़ें';

  @override
  String get removeGstLabel => 'GST हटाएं';

  @override
  String get unitConverterLabel => 'इकाई परिवर्तक';

  @override
  String get clearLabel => 'साफ़ करें';

  @override
  String get optionalLabelHint => 'वैकल्पिक लेबल (उदा., हॉस्टल किराया)';

  @override
  String get calculatorModeTooltip => 'कैलकुलेटर मोड';

  @override
  String get refreshRatesTooltip => 'दरें रीफ़्रेश करें';

  @override
  String get swapCurrenciesTooltip => 'मुद्राएँ बदलें';

  @override
  String get unitLabel => 'इकाई';

  @override
  String get customGstPercent => 'कस्टम GST %';

  @override
  String get addOrEditLabelTooltip => 'लेबल जोड़ें या संपादित करें';

  @override
  String get sidebarExpandTooltip => 'साइडबार फैलाएँ';

  @override
  String get sidebarSmartWealthSuite => 'स्मार्ट वेल्थ सुइट';

  @override
  String get sidebarSearchTooltip => 'MyMoney में कहीं भी खोजें';

  @override
  String get sidebarSearchHint => 'ऐप में खोजें...';

  @override
  String get sidebarClearSearchTooltip => 'खोज साफ़ करें';

  @override
  String get sidebarTabColorsTooltip => 'टैब रंग और चयनकर्ता';

  @override
  String get sidebarTabColorsStudioTooltip => 'टैब रंग स्टूडियो और चयनकर्ता';

  @override
  String get sidebarTabColorsReady => 'MyMoney • टैब रंग तैयार';

  @override
  String get sidebarAddTransactionTooltip => 'लेन-देन जोड़ें';

  @override
  String get sidebarTransferFundsTooltip => 'राशि ट्रांसफ़र करें';

  @override
  String get sidebarRecordEmergencyTooltip => 'आपातकालीन खर्च दर्ज करें';

  @override
  String get sidebarImportStatementTooltip =>
      'स्टेटमेंट आयात करें (PDF / Excel / CSV)';

  @override
  String get sidebarNoLocalMatches => 'कोई स्थानीय परिणाम नहीं';

  @override
  String get sidebarFullSearch => 'पूरी खोज';

  @override
  String sidebarResultsCount(int count) {
    return 'परिणाम ($count)';
  }

  @override
  String get sidebarExpand => 'खोलें';

  @override
  String get sidebarMenu => 'मेनू';

  @override
  String get sidebarWorkspaceTools => 'कार्यस्थान टूल';

  @override
  String get sidebarBudgetPlanner => 'बजट प्लानर';

  @override
  String get sidebarRefundsInterest => 'रिफंड और ब्याज';

  @override
  String get sidebarAutopayReminders => 'ऑटोपे रिमाइंडर';

  @override
  String get sidebarLiveMarkets => 'लाइव बाज़ार';

  @override
  String get sidebarGstBills => 'GST और बिल';

  @override
  String get sidebarTrashRecovery => 'ट्रैश और रिकवरी';

  @override
  String get sidebarWorkspaceAccordion => 'कार्यस्थान अनुभाग';

  @override
  String get calculatorModeCalculator => 'कैलकुलेटर';

  @override
  String get calculatorModeCurrency => 'मुद्रा';

  @override
  String get calculatorModeEmi => 'EMI';

  @override
  String get calculatorModeSip => 'SIP';

  @override
  String get calculatorModeGst => 'GST';

  @override
  String get calculatorModeSplit => 'बिल बाँटें';

  @override
  String get calculatorModeUnits => 'इकाइयाँ';

  @override
  String get calculatorModeHistory => 'इतिहास';

  @override
  String get loanCalculatorLabel => 'लोन कैलकुलेटर';

  @override
  String get calcInvalidExpression => 'अमान्य अभिव्यक्ति';

  @override
  String get calcErrorEmptyExpression => 'अभिव्यक्ति खाली है';

  @override
  String get calcErrorUnexpectedSyntax => 'अप्रत्याशित सिंटैक्स';

  @override
  String get calcErrorMathError => 'गणित की त्रुटि';

  @override
  String get calcErrorInvalidNumber => 'अमान्य संख्या';

  @override
  String calcErrorUnknownToken(String token) {
    return 'अज्ञात टोकन: $token';
  }

  @override
  String calcErrorUnsupportedSymbol(String symbol) {
    return 'असमर्थित प्रतीक: $symbol';
  }

  @override
  String get calcErrorDivisionByZero => 'शून्य से भाग नहीं दे सकते';

  @override
  String get calcErrorIncompleteExpression => 'अधूरी अभिव्यक्ति';

  @override
  String get calcErrorMissingBracket => 'समापन कोष्ठक छूटा है';

  @override
  String calcErrorUnexpectedToken(String token) {
    return 'अप्रत्याशित टोकन: $token';
  }

  @override
  String get calcErrorUndefined => 'अपरिभाषित';

  @override
  String get calcErrorInvalidDomain => 'अमान्य डोमेन';

  @override
  String calcErrorUnknownFunction(String name) {
    return 'अज्ञात फ़ंक्शन: $name';
  }

  @override
  String get calcErrorFactorialWholeNumber =>
      'फैक्टोरियल के लिए पूर्ण संख्या चाहिए';

  @override
  String get calcErrorOverflow => 'सीमा से अधिक';

  @override
  String calcCopiedToClipboard(String amount) {
    return '$amount क्लिपबोर्ड पर कॉपी किया गया।';
  }

  @override
  String get calcScientificMode => 'वैज्ञानिक';

  @override
  String get calcBasicMode => 'बुनियादी';

  @override
  String calcAmountCurrency(String currency) {
    return 'राशि ($currency)';
  }

  @override
  String get calcRatesUnavailable =>
      'दरें उपलब्ध नहीं हैं (इंटरनेट या कैश किए गए आधार की जाँच करें)।';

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
    return 'आखिरी अपडेट: $date · $source';
  }

  @override
  String get calcOfflineCache => 'ऑफ़लाइन कैश';

  @override
  String get calcLiveViaFrankfurter => 'Frankfurter से लाइव';

  @override
  String calcConvertedTitle(String amount, String currency) {
    return '$amount $currency में बदला गया';
  }

  @override
  String get calcDailyPayment => 'दैनिक भुगतान';

  @override
  String get calcWeeklyPayment => 'साप्ताहिक भुगतान';

  @override
  String get calcMonthlyEmi => 'मासिक EMI';

  @override
  String get calcYearlyPayment => 'वार्षिक भुगतान';

  @override
  String get calcEmiLoanCalculator => 'EMI / लोन कैलकुलेटर';

  @override
  String calcLoanPrincipal(String currency) {
    return 'लोन मूलधन ($currency)';
  }

  @override
  String get calcAnnualInterestRate => 'वार्षिक ब्याज दर (%)';

  @override
  String calcTenure(String unit) {
    return 'अवधि ($unit)';
  }

  @override
  String get calcTotalInterest => 'कुल ब्याज';

  @override
  String get calcTotalPayment => 'कुल भुगतान';

  @override
  String calcUseInTransaction(String label) {
    return 'लेन-देन में $label इस्तेमाल करें';
  }

  @override
  String calcLoanTitle(String label) {
    return 'लोन $label';
  }

  @override
  String get calcSipCompoundCalculator => 'SIP / चक्रवृद्धि कैलकुलेटर';

  @override
  String calcMonthlyInvestment(String currency) {
    return 'मासिक निवेश ($currency)';
  }

  @override
  String get calcExpectedAnnualReturn => 'अपेक्षित वार्षिक रिटर्न (%)';

  @override
  String calcTimePeriod(String unit) {
    return 'समय अवधि ($unit)';
  }

  @override
  String get calcTotalInvested => 'कुल निवेश';

  @override
  String get calcEstimatedReturns => 'अनुमानित रिटर्न';

  @override
  String get calcEstimatedValue => 'अनुमानित मूल्य';

  @override
  String get calcUseMonthlySipInTransaction =>
      'लेन-देन में मासिक SIP इस्तेमाल करें';

  @override
  String get calcMonthlySipTitle => 'मासिक SIP';

  @override
  String get calcGstStackedDiscount => 'GST और क्रमिक छूट';

  @override
  String get calcGstRateExamples => 'उदा., 0.25, 2.5, 3, 7.5';

  @override
  String calcDiscountNumber(int count) {
    return 'छूट $count (%)';
  }

  @override
  String get calcTaxableValue => 'कर योग्य मूल्य';

  @override
  String calcGstAtRate(String rate) {
    return 'GST ($rate%)';
  }

  @override
  String get calcFinalTotal => 'अंतिम कुल';

  @override
  String get calcUseTotalInTransaction => 'लेन-देन में कुल राशि इस्तेमाल करें';

  @override
  String get calcPurchaseIncludingGst => 'खरीद (GST सहित)';

  @override
  String get calcSplitBillTip => 'बिल बाँटें और टिप';

  @override
  String get calcPeopleLabel => 'लोग: ';

  @override
  String get calcNoTip => 'टिप नहीं';

  @override
  String calcTipPercent(int percent) {
    return '+$percent% टिप';
  }

  @override
  String calcTotalBill(String currency) {
    return 'कुल बिल ($currency)';
  }

  @override
  String get calcTipAmount => 'टिप राशि';

  @override
  String get calcGrandTotal => 'कुल योग';

  @override
  String get calcPerPerson => 'प्रति व्यक्ति';

  @override
  String get calcAddMyShare => 'मेरा हिस्सा जोड़ें';

  @override
  String get calcSplitBillShareTitle => 'बिल का मेरा हिस्सा';

  @override
  String get calcValueLabel => 'मान';

  @override
  String get calcHistoryEmptyState =>
      'आपकी सहेजी गई गणनाएँ यहाँ दिखेंगी। प्रविष्टि सहेजने के लिए कैलकुलेटर टैब में = दबाएँ; चाहें तो लेबल भी जोड़ें।';

  @override
  String calcHistoryTapeCount(int count) {
    return 'गणना इतिहास ($count)';
  }

  @override
  String get calcUnitCategoryLength => 'लंबाई';

  @override
  String get calcUnitCategoryWeight => 'वज़न';

  @override
  String get calcUnitCategoryArea => 'क्षेत्रफल';

  @override
  String get calcUnitCategoryData => 'डेटा';

  @override
  String get calcUnitCategoryTime => 'समय';

  @override
  String get calcUnitCategoryTemperature => 'तापमान';

  @override
  String get durationDays => 'दिन';

  @override
  String get durationWeeks => 'सप्ताह';

  @override
  String get durationMonths => 'महीने';

  @override
  String get durationYears => 'वर्ष';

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
  String get calcUnitFoot => 'फुट';

  @override
  String get calcUnitYard => 'गज';

  @override
  String get calcUnitMile => 'मील';

  @override
  String get calcUnitMilligram => 'मिलीग्राम';

  @override
  String get calcUnitGram => 'ग्राम';

  @override
  String get calcUnitKilogram => 'किलोग्राम';

  @override
  String get calcUnitMetricTon => 'मीट्रिक टन';

  @override
  String get calcUnitOunce => 'औंस';

  @override
  String get calcUnitPound => 'पाउंड';

  @override
  String get calcUnitSquareMeter => 'वर्ग मीटर';

  @override
  String get calcUnitSquareFoot => 'वर्ग फुट';

  @override
  String get calcUnitSquareKm => 'वर्ग किमी';

  @override
  String get calcUnitAcre => 'एकड़';

  @override
  String get calcUnitHectare => 'हेक्टेयर';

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
  String get calcUnitSecond => 'सेकंड';

  @override
  String get calcUnitMinute => 'मिनट';

  @override
  String get calcUnitHour => 'घंटा';

  @override
  String get calcUnitCelsius => 'सेल्सियस';

  @override
  String get calcUnitFahrenheit => 'फ़ारेनहाइट';

  @override
  String get calcUnitKelvin => 'केल्विन';

  @override
  String get accountAddTitle => 'एक और खाता जोड़ें';

  @override
  String get accountAddDescription =>
      'मौजूदा सत्र या डेटा खोए बिना अपने व्यक्तिगत मनी प्रोफ़ाइल के बीच बदलें।';

  @override
  String get accountAddExistingTitle => 'मौजूदा खाता जोड़ें';

  @override
  String get accountAddExistingDescription =>
      'दूसरे प्रोफ़ाइल में साइन इन करें और यह सत्र चालू रखें';

  @override
  String get accountCreateNewTitle => 'नया खाता बनाएँ';

  @override
  String get accountCreateNewDescription =>
      'निजी डेटा और ईमेल सत्यापन के साथ नया प्रोफ़ाइल बनाएँ';

  @override
  String accountLogoutQuestion(String username) {
    return '@$username से लॉग आउट करें?';
  }

  @override
  String get accountLogoutDescription =>
      'आपके वित्तीय रिकॉर्ड, निवेश, शेष राशि और कस्टम थीम आपके व्यक्तिगत खाता फ़ोल्डर में सुरक्षित रहेंगे। फिर से साइन इन करके वहीं से शुरू करें जहाँ आपने छोड़ा था।';

  @override
  String accountSwitchTo(String username) {
    return '@$username पर स्विच करें';
  }

  @override
  String accountUnlockTitle(String username) {
    return '@$username अनलॉक करें';
  }

  @override
  String get accountUnlockDescription =>
      'सुरक्षित रूप से स्विच करने के लिए इस खाते का पासवर्ड दर्ज करें।';

  @override
  String get accountPasswordLabel => 'पासवर्ड';

  @override
  String get accountShowPassword => 'पासवर्ड दिखाएँ';

  @override
  String get accountHidePassword => 'पासवर्ड छिपाएँ';

  @override
  String accountSwitchFailed(String error) {
    return 'खाते स्विच नहीं हो सके: $error';
  }

  @override
  String get accountUnlocking => 'अनलॉक हो रहा है...';

  @override
  String get accountUnlockButton => 'खाता अनलॉक करें';

  @override
  String accountDeleteQuestion(String username) {
    return '@$username हटाएँ?';
  }

  @override
  String get accountDeleteDescription =>
      'इससे केवल यह उपयोगकर्ता प्रोफ़ाइल, सहेजी गई प्राथमिकताएँ और खाता वॉल्ट फ़ोल्डर स्थायी रूप से हटेंगे। इस डिवाइस के अन्य खाते प्रभावित नहीं होंगे। यह कार्रवाई वापस नहीं ली जा सकती।';

  @override
  String accountDeleteConfirmationHint(String username) {
    return 'DELETE या $username टाइप करें';
  }

  @override
  String get accountReenterPassword => 'अपना पासवर्ड फिर से दर्ज करें';

  @override
  String get accountDeletePermanently => 'स्थायी रूप से हटाएँ';

  @override
  String get noExactMatchesMyMoney => 'MyMoney में कोई सटीक परिणाम नहीं मिला।';

  @override
  String get globalSearchHint => 'लेन-देन, शेयर, बजट, रिफ़ंड, थीम खोजें...';

  @override
  String get clearSearchTooltip => 'खोज साफ़ करें';

  @override
  String get iLentLabel => 'मैंने उधार दिया';

  @override
  String get iBorrowedLabel => 'मैंने उधार लिया';

  @override
  String get noInterestLabel => 'बिना ब्याज';

  @override
  String get simpleInterestLabel => 'साधारण ब्याज';

  @override
  String get compoundInterestAnnual => 'चक्रवृद्धि ब्याज (वार्षिक)';

  @override
  String get remindBeforeDueDate => 'देय तिथि से पहले याद दिलाएं:';

  @override
  String get recordLabel => 'दर्ज करें';

  @override
  String get newIouLabel => 'नया उधार रिकॉर्ड';

  @override
  String get noLentBorrowedYet => 'अभी तक कोई उधार प्रविष्टि नहीं';

  @override
  String get repayLabel => 'चुकाएं';

  @override
  String get loanAmortizationTitle => 'लोकल लोन परिशोधन कैलकुलेटर';

  @override
  String get paymentCol => 'भुगतान';

  @override
  String get principalCol => 'मूलधन';

  @override
  String get interestCol => 'ब्याज';

  @override
  String get balanceCol => 'शेष';

  @override
  String get personCounterpartyLabel => 'व्यक्ति / प्रतिपक्ष';

  @override
  String get personNameHint => 'उदा. राहुल शर्मा';

  @override
  String get principalAmountInr => 'मूल राशि (₹)';

  @override
  String get interestTypeOptional => 'ब्याज प्रकार (वैकल्पिक)';

  @override
  String get clearDueDateTooltip => 'देय तिथि हटाएं';

  @override
  String get customReminderDaysLabel => 'देय तिथि से कितने दिन पहले याद दिलाएं';

  @override
  String get notesOptionalLabel => 'नोट्स (वैकल्पिक)';

  @override
  String get repaymentAmountInr => 'चुकौती राशि (₹)';

  @override
  String get deleteEntryTooltip => 'प्रविष्टि हटाएं';

  @override
  String get loanPrincipalInr => 'लोन मूलधन (₹)';

  @override
  String get annualRatePercent => 'वार्षिक दर (%)';

  @override
  String get widgetStyleSavedSynced => 'विजेट शैली सहेजी और सिंक की गई।';

  @override
  String get galleryImageSelected =>
      'गैलरी छवि चुनी गई। इस सत्र के लिए पूर्वावलोकन अपडेट हुआ।';

  @override
  String get couldNotOpenGallery => 'फ़ोटो गैलरी खोली नहीं जा सकी।';

  @override
  String get keepOneMarketSymbol => 'कम से कम 1 बाज़ार प्रतीक चुना रहने दें।';

  @override
  String get maxFourMarketSymbols => 'विजेट अधिकतम 4 बाज़ार प्रतीक दिखाते हैं।';

  @override
  String get widgetsRefreshedLatest => 'विजेट नवीनतम डेटा से रीफ़्रेश हुए।';

  @override
  String get addToIosHomeScreen => 'iOS होम स्क्रीन पर जोड़ें';

  @override
  String get iosPinRestrictionNotice =>
      'Apple ऐप्स को विजेट स्वतः पिन करने से रोकता है। इन 3 आसान चरणों का पालन करें:';

  @override
  String get quickBalanceWidgetName => 'त्वरित शेष (नकद + कार्ड + UPI)';

  @override
  String get monthlySummaryWidgetName => 'मासिक सारांश';

  @override
  String get liveMarketRatesWidgetName => 'लाइव बाज़ार दरें';

  @override
  String get customizeAppearanceDesc =>
      'रंग, पृष्ठभूमि शैली और होम-स्क्रीन विजेट पर क्या दिखे यह चुनें।';

  @override
  String get colorThemeLabel => 'रंग थीम';

  @override
  String get visualBackgroundLabel => 'विज़ुअल पृष्ठभूमि';

  @override
  String get galleryPhotoLabel => 'गैलरी फ़ोटो';

  @override
  String get hideBalanceByDefault => 'डिफ़ॉल्ट रूप से शेष छिपाएं';

  @override
  String get hideBalanceByDefaultHint =>
      'दिखाने या छिपाने के लिए विजेट पर आँख आइकन टैप करें';

  @override
  String get showMonthlySummaryLabel => 'मासिक सारांश दिखाएं';

  @override
  String get showQuickActionButtons => 'क्विक एक्शन बटन दिखाएं';

  @override
  String get liveWidgetPreviewTitle => 'MyMoney लाइव विजेट पूर्वावलोकन';

  @override
  String get totalBalanceBreakdownLabel => 'कुल शेष (नकद + कार्ड + UPI)';

  @override
  String get includedAcrossPlatforms => 'सभी प्लेटफ़ॉर्म पर शामिल';

  @override
  String get widgetTypeLabel => 'विजेट प्रकार';

  @override
  String chartCacheReadError(String error) {
    return 'सहेजा गया चार्ट डेटा पढ़ा नहीं जा सका: $error';
  }

  @override
  String marketTickerAlreadyTracked(String ticker) {
    return '$ticker पहले से आपकी सूची में है।';
  }

  @override
  String marketAddInstrumentError(String instrument, String error) {
    return '$instrument जोड़ा नहीं जा सका: $error';
  }

  @override
  String get marketProviderServerError =>
      'डेटा प्रदाता ने HTTP 500 लौटाया। सहेजा डेटा दिखाया जा रहा है; बाद में रीफ़्रेश करें।';

  @override
  String get marketProviderUnavailable =>
      'डेटा प्रदाता अभी उपलब्ध नहीं है। सहेजा डेटा दिखाया जा रहा है; बाद में प्रयास करें।';

  @override
  String marketProviderRefreshError(String error) {
    return 'प्रदाता रीफ़्रेश नहीं हो सका। उपलब्ध सहेजा डेटा दिखाया जा रहा है। $error';
  }

  @override
  String get marketAllInRange => 'पूरी अवधि';

  @override
  String marketLastBars(int count) {
    return 'आख़िरी $count';
  }

  @override
  String refundPreviewDaysBlocked(int count) {
    return 'अवसर लागत का लाइव पूर्वावलोकन ($count दिन से रुका)';
  }

  @override
  String refundPreviewInterestAndExpected(String interest, String expected) {
    return 'अनुमानित बैंक ब्याज: $interest • अनुमानित कुल: $expected';
  }

  @override
  String refundDeleteError(String error) {
    return 'रिफ़ंड प्रविष्टि हटाई नहीं जा सकी: $error';
  }

  @override
  String refundRestoreError(String error) {
    return 'रिफ़ंड प्रविष्टि पुनर्स्थापित नहीं हो सकी: $error';
  }

  @override
  String refundFilterAllCount(int count) {
    return 'सभी ($count)';
  }

  @override
  String refundFilterDuplicatesCount(int count) {
    return 'डुप्लिकेट ($count)';
  }

  @override
  String refundFilterPendingCount(int count) {
    return 'लंबित ($count)';
  }

  @override
  String refundFilterReceivedCount(int count) {
    return 'प्राप्त ($count)';
  }

  @override
  String refundFilterOverdueCount(int count) {
    return 'अतिदेय ($count)';
  }

  @override
  String refundUndoDeleted(String source) {
    return '\"$source\" हटाया गया';
  }

  @override
  String statementHistogramBins(int count) {
    return '$count बिन';
  }

  @override
  String statementTopMerchants(int count) {
    return 'शीर्ष $count';
  }

  @override
  String statementPdfOpened(String name) {
    return 'सिस्टम PDF व्यूअर में $name खोला गया';
  }

  @override
  String statementPdfSaved(String location) {
    return 'PDF रिपोर्ट सहेजी गई: $location';
  }

  @override
  String statementPdfExportError(String error) {
    return 'PDF एक्सपोर्ट नहीं हो सका: $error';
  }

  @override
  String transactionSaveError(String error) {
    return 'लेन-देन सहेजा नहीं जा सका: $error';
  }

  @override
  String transferSaveError(String error) {
    return 'ट्रांसफ़र सहेजा नहीं जा सका: $error';
  }

  @override
  String emergencyPaymentSaveError(String error) {
    return 'आपातकालीन भुगतान सहेजा नहीं जा सका: $error';
  }

  @override
  String transferCompleteError(String error) {
    return 'ट्रांसफ़र पूरा नहीं हो सका: $error';
  }

  @override
  String emergencyConfirmDetails(String action, String amount, String reason) {
    return 'आपातकालीन भुगतान के रूप में ₹$amount $action?\n\nकारण: $reason';
  }

  @override
  String get investmentNoActiveAccount => 'कोई सक्रिय धन खाता नहीं मिला।';

  @override
  String get investmentCouldNotLoad => 'निवेश डेटा लोड नहीं हो सका।';

  @override
  String get clearInvestmentSearchTooltip => 'निवेश खोज साफ़ करें';

  @override
  String get portfolioCostValueTitle => 'पोर्टफोलियो लागत बनाम मूल्य';

  @override
  String get portfolioCostValueSubtitle =>
      'हर संपत्ति की निवेश लागत और नवीनतम मूल्य की तुलना करें • ज़ूम योग्य';

  @override
  String get moveToTrashTooltip => 'ट्रैश में ले जाएँ';

  @override
  String get assetTypeLabel => 'संपत्ति का प्रकार';

  @override
  String get goldPurityLabel => 'सोने की शुद्धता';

  @override
  String get selectHoldingLabel => 'होल्डिंग चुनें';

  @override
  String get schemeOrFundNameLabel => 'स्कीम / म्यूचुअल फ़ंड का नाम';

  @override
  String get assetNameLabel => 'संपत्ति का नाम';

  @override
  String get stockSymbolLabel => 'शेयर प्रतीक (Groww लाइव और ऐतिहासिक)';

  @override
  String get mfSchemeCodeLabel => 'AMFI स्कीम कोड (वैकल्पिक)';

  @override
  String get etfTickerSymbolLabel => 'ETF / टिकर प्रतीक (वैकल्पिक)';

  @override
  String get optionalSymbolLabel => 'प्रतीक (वैकल्पिक)';

  @override
  String get quantityUnitLabel => 'मात्रा की इकाई';

  @override
  String get gramUnit => 'ग्राम';

  @override
  String get kilogramUnit => 'किलोग्राम';

  @override
  String get shareUnit => 'शेयर';

  @override
  String get genericUnit => 'इकाई';

  @override
  String get amountInvestedLabel => 'निवेश की गई राशि (₹)';

  @override
  String get quantityLabel => 'मात्रा';

  @override
  String get validRateError => 'मान्य दर दर्ज करें';

  @override
  String get moneyAccountLabel => 'धन खाता';

  @override
  String get transactionDateLabel => 'लेन-देन की तारीख';

  @override
  String get confirmSaleLabel => 'बिक्री की पुष्टि करें';

  @override
  String get confirmPurchaseLabel => 'खरीद की पुष्टि करें';

  @override
  String get investmentRefreshMarketPrices =>
      'सहेजी गई बाज़ार दरें रीफ़्रेश करें';

  @override
  String get investmentRefreshSuccess =>
      'बाज़ार दरें सफलतापूर्वक रीफ़्रेश हुईं।';

  @override
  String get investmentRefreshFallback =>
      'अभी रीफ़्रेश नहीं हो सका। पिछली सहेजी गई बाज़ार दरें दिखाई जा रही हैं।';

  @override
  String get autopayScreenTitle => 'ऑटो-डेबिट अलर्ट';

  @override
  String get autopayScreenSubtitle =>
      'ऑटोपे तारीखें ट्रैक करें और हर डेबिट से पहले शेष राशि के रिमाइंडर पाएँ।';

  @override
  String get autopayAddButton => 'ऑटोपे जोड़ें';

  @override
  String get autopayEmptyTitle => 'कोई ऑटो-डेबिट मैंडेट नहीं';

  @override
  String get autopayEmptyHint =>
      'सब्सक्रिप्शन, SIP, EMI या कार्ड ऑटोपे जोड़ें और 1 दिन, 2 दिन या कस्टम दिन पहले अलर्ट चुनें।';

  @override
  String get autopayRetry => 'पुनः प्रयास करें';

  @override
  String get feedbackNoExactMatches => 'MyMoney में कोई सटीक परिणाम नहीं मिला।';

  @override
  String refundLoadError(String error) {
    return 'रिफ़ंड रिकॉर्ड लोड नहीं हो सके: $error';
  }

  @override
  String marketStocksSubtitle(String symbol) {
    return 'Groww लाइव स्टॉक्स (NSE/BSE) • $symbol';
  }

  @override
  String marketEtfsSubtitle(String symbol) {
    return 'Groww लाइव ETF • $symbol • ₹/यूनिट';
  }

  @override
  String marketCopperSubtitle(String source) {
    return '$source + Frankfurter USD/INR • ₹/kg';
  }

  @override
  String get marketDefaultSubtitle =>
      'TrackLivePrice + Dharun IBJA दैनिक बेंचमार्क • ₹/ग्राम';

  @override
  String get searchHomeTitle => 'होम अवलोकन';

  @override
  String get searchHomeSubtitle =>
      'कुल शेष, मासिक आय/खर्च और त्वरित कार्रवाइयाँ';

  @override
  String get searchTransactionsTitle => 'लेन-देन और फ़िल्टर';

  @override
  String get searchTransactionsSubtitle =>
      'सभी प्रविष्टियाँ खोजें और राशि, कार्ड, श्रेणी या तारीख से फ़िल्टर करें';

  @override
  String get searchAnalysisTitle => 'विश्लेषण और जानकारी';

  @override
  String get searchAnalysisSubtitle =>
      'बार, लाइन, पाई, हिस्टोग्राम चार्ट और कार्ड/खाता विवरण';

  @override
  String get searchBudgetsTitle => 'बजट';

  @override
  String get searchBudgetsSubtitle => 'खर्च सीमा और मासिक बजट ट्रैकिंग';

  @override
  String get searchEmergencyTitle => 'आपातकालीन भुगतान';

  @override
  String get searchEmergencySubtitle => 'नियमित बजट से अलग रखे गए तत्काल खर्च';

  @override
  String get searchRefundsTitle => 'रिफ़ंड ट्रैकर';

  @override
  String get searchRefundsSubtitle =>
      'रुके रिफ़ंड, रोके गए दिन, बैंक ब्याज और कमी की गणना';

  @override
  String get searchAutopayTitle => 'ऑटो-डेबिट अलर्ट (ऑटोपे)';

  @override
  String get searchAutopaySubtitle => 'आवर्ती मैंडेट और न्यूनतम शेष रिमाइंडर';

  @override
  String get searchPortfolioTitle => 'निवेश पोर्टफोलियो';

  @override
  String get searchPortfolioSubtitle =>
      'होल्डिंग, सोना, चाँदी, शेयर, म्यूचुअल फ़ंड और खरीद/बिक्री';

  @override
  String get searchMarketsTitle => 'मार्केट वॉच और लाइव चार्ट';

  @override
  String get searchMarketsSubtitle =>
      'लाइव सोना, चाँदी, तांबा, स्क्रैप, ETF और Groww शेयर कैंडल';

  @override
  String get searchBullionTitle => 'सोने और चाँदी के लाइव भाव';

  @override
  String get searchBullionSubtitle =>
      'मार्केट वॉच • भारतीय बुलियन और ऐतिहासिक ग्राफ़';

  @override
  String get searchCopperTitle => 'भौतिक तांबा और स्क्रैप';

  @override
  String get searchCopperSubtitle =>
      'मार्केट वॉच • LME/INR तांबा और स्क्रैप भाव';

  @override
  String get searchEtfsTitle => 'ETF और कस्टम शेयर (Groww)';

  @override
  String get searchEtfsSubtitle =>
      'मार्केट वॉच • NIFTYBEES, GOLDBEES, TCS, RELIANCE और लाइव खोज';

  @override
  String get searchAccountsTitle => 'कार्ड और खाता प्रबंधक';

  @override
  String get searchAccountsSubtitle =>
      'नामित नकद, कार्ड और बैंक/UPI खाते जोड़ें या नाम बदलें';

  @override
  String get searchStatementTitle => 'बैंक स्टेटमेंट इम्पोर्ट और PDF विश्लेषण';

  @override
  String get searchStatementSubtitle =>
      'CSV, Excel (.xlsx) और PDF स्टेटमेंट स्मार्ट-सॉर्ट करें';

  @override
  String get searchSmsTitle => 'SMS और नोटिफ़िकेशन ऑटो-डिटेक्ट';

  @override
  String get searchSmsSubtitle =>
      'Android SMS/UPI ऐप लिसनर और ऑटो-फ़ीड अलर्ट कॉन्फ़िगर करें';

  @override
  String get searchCardOffersTitle => 'कार्ड ऑफ़र और पॉइंट ऑप्टिमाइज़र';

  @override
  String get searchCardOffersSubtitle =>
      'छूट, लाउंज सुविधा, शुल्क छूट और रिवॉर्ड रिडेम्पशन';

  @override
  String get searchStudentOffersTitle => 'छात्र ऑफ़र और छूट';

  @override
  String get searchStudentOffersSubtitle =>
      'सॉफ़्टवेयर, AI टूल, क्लाउड और छात्रों के लिए चुने मुफ़्त ऑफ़र';

  @override
  String get searchThemesTitle => 'टैब रंग स्टूडियो और थीम';

  @override
  String get searchThemesSubtitle => 'हर टैब का पूरा रंग पैलेट और HSV कलर पिकर';

  @override
  String get statementSelectChartsDescription =>
      'स्क्रीन पर दिखाने और PDF में शामिल करने के लिए चार्ट और सारांश तालिकाएँ चुनें।';

  @override
  String get statementClearAll => 'सभी साफ़ करें';

  @override
  String get statementSelectAll => 'सभी चुनें';

  @override
  String get statementPeriodGrouping => 'समय अवधि समूह';

  @override
  String get statementHistogramBrackets => 'हिस्टोग्राम ब्रैकेट';

  @override
  String get statementTopMerchantsLimit => 'शीर्ष मर्चेंट सीमा';

  @override
  String get statementNoPeriodBars => 'अवधि का कोई बार डेटा उपलब्ध नहीं है।';

  @override
  String get statementNoCashflow => 'कैशफ़्लो ट्रैजेक्टरी उपलब्ध नहीं है।';

  @override
  String get statementNoExpenseCategories =>
      'स्टेटमेंट में खर्च की श्रेणियाँ नहीं मिलीं।';

  @override
  String get statementNoHistogramBins => 'कोई बिन उपलब्ध नहीं है।';

  @override
  String get statementExecutiveInsightsTitle => 'वित्तीय मुख्य जानकारी';

  @override
  String get statementExecutiveInsightsSubtitle =>
      'इस फ़ाइल से स्वचालित रूप से निकाले गए कैशफ़्लो, मर्चेंट और खर्च के प्रमुख पैटर्न';

  @override
  String get statementWeekdayPatternTitle => 'सप्ताह के दिनों का खर्च पैटर्न';

  @override
  String get statementWeekdayPatternSubtitle =>
      'सप्ताह के दिन बनाम सप्ताहांत खर्च वितरण (सोम–रवि) • ज़ूम योग्य';

  @override
  String statementBracketTooltip(String value) {
    return 'ब्रैकेट ₹$value';
  }

  @override
  String statementLargestTransactionsTitle(int count) {
    return 'शीर्ष $count सबसे बड़े लेन-देन';
  }

  @override
  String get statementLargestTransactionsSubtitle =>
      'स्टेटमेंट में सबसे बड़ी एकल राशि की आय और खर्च';

  @override
  String get statementTopMerchantsTitle => 'शीर्ष मर्चेंट और भुगतानकर्ता';

  @override
  String statementTopMerchantsSubtitle(int count) {
    return 'कुल राशि के आधार पर क्रमित शीर्ष मर्चेंट और भुगतानकर्ता ($count दिखाए गए)';
  }

  @override
  String get statementSectionIncomeExpenseTitle => 'आय बनाम खर्च बार चार्ट';

  @override
  String get statementSectionIncomeExpenseSubtitle =>
      'कस्टम दिन, सप्ताह या महीनों में क्रेडिट और डेबिट की तुलना करें';

  @override
  String get statementSectionCashflowTitle =>
      'संचयी शुद्ध कैशफ़्लो / बचत लाइन ग्राफ़';

  @override
  String get statementSectionCashflowSubtitle =>
      'चलता शुद्ध कैशफ़्लो, उच्च/निम्न और बचत की दिशा';

  @override
  String get statementSectionCategoryTitle =>
      'श्रेणी-वार खर्च डोनट / पाई चार्ट';

  @override
  String get statementSectionCategorySubtitle =>
      'मर्चेंट श्रेणी के अनुसार समूहित खर्च का हिस्सा';

  @override
  String get statementSectionHistogramTitle => 'लेन-देन राशि वितरण हिस्टोग्राम';

  @override
  String get statementSectionHistogramSubtitle =>
      'कॉन्फ़िगर करने योग्य रुपये के अंतरालों में आवृत्ति वितरण';

  @override
  String get statementSectionMerchantsTitle =>
      'शीर्ष मर्चेंट / लेन-देन सारांश तालिका';

  @override
  String get statementSectionMerchantsSubtitle =>
      'क्रमित मर्चेंट, बड़े लेन-देन और कैशफ़्लो जानकारी';

  @override
  String statementInsightTopCategory(
    String category,
    String percent,
    int count,
  ) {
    return 'शीर्ष खर्च श्रेणी: $category ($count लेन-देन में खर्च का $percent%)।';
  }

  @override
  String statementInsightHighestPayee(
    String merchant,
    int count,
    String amount,
  ) {
    return 'सबसे अधिक खर्च वाला भुगतानकर्ता: $merchant ($count बार, कुल ₹$amount)।';
  }

  @override
  String statementInsightPeakOutflow(String period, String amount) {
    return 'सबसे अधिक खर्च की अवधि: $period (₹$amount खर्च)।';
  }

  @override
  String statementInsightWeekdayWeekend(
    String weekday,
    String weekend,
    String percent,
  ) {
    return 'सप्ताह के दिन बनाम सप्ताहांत खर्च: कार्यदिवस ₹$weekday, सप्ताहांत ₹$weekend ($percent%)।';
  }

  @override
  String statementInsightCoverage(String ratio, int days) {
    return 'कैशफ़्लो कवरेज अनुपात: $days दिनों में खर्च की तुलना में $ratio गुना आय।';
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
    return 'अवधि: $start – $end • $transactions लेन-देन ($incomeCount क्रेडिट, $expenseCount डेबिट) • $fileType';
  }

  @override
  String get statementTotalIncome => 'कुल आय';

  @override
  String get statementTotalExpense => 'कुल खर्च';

  @override
  String get statementNetCashflow => 'शुद्ध कैशफ़्लो';

  @override
  String get statementSavingsRate => 'बचत दर';

  @override
  String get statementAverageDailySpend => 'औसत दैनिक खर्च';

  @override
  String get statementMedianAverageDebit => 'माध्यिका / औसत डेबिट';

  @override
  String get statementIncomeExpenseChartHint =>
      'ज़ूम करने के लिए पिंच, स्क्रॉल व्हील या + / − का उपयोग करें; सटीक विवरण के लिए बार पर टैप या होवर करें';

  @override
  String statementCashflowPeakLow(String peak, String low) {
    return 'उच्चतम $peak • न्यूनतम $low';
  }

  @override
  String statementHistogramDistribution(int count) {
    return 'लेन-देन आकार वितरण के $count ब्रैकेट • ज़ूम योग्य';
  }

  @override
  String get statementExportReady =>
      'आपकी कस्टम स्टैंडअलोन वित्तीय रिपोर्ट (KPI ग्रिड, जानकारी, Y-अक्ष वेक्टर ग्राफ़ और मर्चेंट तालिकाएँ) तैयार है:';

  @override
  String get statementSaveDialogTitle => 'स्टेटमेंट विश्लेषण रिपोर्ट सहेजें';

  @override
  String get statementIncomeLegend => 'आय';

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
    return 'स्लाइस ज़ूम/स्क्रॉल/टैप करें • $count श्रेणियों में कुल खर्च $total';
  }

  @override
  String statementCategorySelectionSummary(
    String category,
    String amount,
    String percent,
    int count,
    String average,
  ) {
    return '$category: $amount ($percent% • $count लेन-देन • औसत $average)';
  }

  @override
  String get statementAllLabel => 'सभी';

  @override
  String autopayLoadError(String error) {
    return 'ऑटो-डेबिट मैंडेट लोड नहीं हो सके: $error';
  }

  @override
  String get autopayFormAddTitle => 'ऑटो-डेबिट मैंडेट जोड़ें';

  @override
  String get autopayFormEditTitle => 'ऑटो-डेबिट मैंडेट संपादित करें';

  @override
  String get autopayFormHint =>
      'आवर्ती डेबिट से पहले रिमाइंडर पाएँ ताकि लिंक किए गए कार्ड या खाते में पर्याप्त शेष रहे।';

  @override
  String get autopayServiceName => 'सेवा / मैंडेट का नाम';

  @override
  String get autopayServiceNameHint =>
      'उदा. Netflix, SIP, Home WiFi, Credit Bill';

  @override
  String autopayAmountCurrency(String currency) {
    return 'राशि ($currency)';
  }

  @override
  String get autopayBillingCycle => 'बिलिंग चक्र';

  @override
  String get autopayWeekly => 'साप्ताहिक';

  @override
  String get autopayMonthly => 'मासिक';

  @override
  String get autopayQuarterly => 'तिमाही';

  @override
  String get autopayYearly => 'वार्षिक';

  @override
  String get autopayNextDebitDate => 'अगली ऑटो-डेबिट तारीख';

  @override
  String get autopayLinkedAccountCard => 'लिंक किया गया खाता / कार्ड';

  @override
  String get autopayPaymentMode => 'भुगतान का तरीका';

  @override
  String get autopayCardMethod => 'कार्ड';

  @override
  String get autopayCashMethod => 'नकद';

  @override
  String get autopayRemindBefore => 'ऑटो-डेबिट से पहले याद दिलाएँ';

  @override
  String get autopayOneDayBefore => '1 दिन पहले';

  @override
  String get autopayTwoDaysBefore => '2 दिन पहले';

  @override
  String get autopayCustomDays => 'कस्टम दिन';

  @override
  String get autopayCustomLeadTime => 'अलर्ट कितने दिन पहले (दिन)';

  @override
  String get autopayCustomDaysHint => 'उदा. 3, 5, 7';

  @override
  String get autopayMandateValidation =>
      'मैंडेट का नाम और सकारात्मक राशि दर्ज करें।';

  @override
  String get autopayDaysValidation =>
      'अलर्ट 0 से 60 दिन पहले के बीच होना चाहिए।';

  @override
  String get autopaySaveAlert => 'ऑटो-डेबिट अलर्ट सहेजें';

  @override
  String get autopayUpdateMandate => 'मैंडेट अपडेट करें';

  @override
  String autopayDeleteError(String error) {
    return 'ऑटो-डेबिट हटाया नहीं जा सका: $error';
  }

  @override
  String autopayUndoDeleted(String name) {
    return '\"$name\" हटाया गया';
  }

  @override
  String get autopayActiveMandates => 'सक्रिय मैंडेट';

  @override
  String get autopayScheduledTotal => 'निर्धारित कुल राशि';

  @override
  String get autopayDueAlertWindow => 'अलर्ट अवधि में देय';

  @override
  String get autopayMinimumBalanceReminders =>
      'न्यूनतम शेष बनाए रखने के रिमाइंडर';

  @override
  String get autopayDueToday => 'आज देय';

  @override
  String get autopayDueTomorrow => 'कल देय';

  @override
  String get autopayPaused => 'रुका हुआ';

  @override
  String autopayInDays(int days) {
    return '$days दिनों में';
  }

  @override
  String autopayOverdueDays(int days) {
    return '$days दिन अतिदेय';
  }

  @override
  String autopayAlertDaysBefore(int days) {
    return 'अलर्ट: $days दिन पहले';
  }

  @override
  String get autopayAlertDaysBeforeSingular => 'अलर्ट: 1 दिन पहले';

  @override
  String autopayNextDebitSummary(String cycle, String date) {
    return '$cycle • अगला डेबिट $date';
  }

  @override
  String autopayAccountBalance(String name, String type, String balance) {
    return '$name ($type • शेष $balance)';
  }

  @override
  String get autopayActive => 'सक्रिय';

  @override
  String get autopayNextCycle => 'अगला चक्र';

  @override
  String get autopayEdit => 'संपादित करें';

  @override
  String get autopayDelete => 'हटाएँ';

  @override
  String get autopayToday => 'आज';

  @override
  String get autopayTomorrow => 'कल';

  @override
  String autopayInDaysLower(int days) {
    return '$days दिनों में';
  }

  @override
  String autopayAlertReminder(
    String name,
    String amount,
    String when,
    String required,
    String account,
  ) {
    return '• $name ($amount) का डेबिट $when होगा — $account में कम से कम $required रखें।';
  }

  @override
  String autopayShortBalanceWarning(String balance, String shortfall) {
    return ' वर्तमान शेष $balance है, $shortfall कम!';
  }

  @override
  String get autopayAddTooltip => 'ऑटोपे जोड़ें';

  @override
  String get statementCreditType => 'क्रेडिट';

  @override
  String get statementDebitType => 'डेबिट';

  @override
  String get statementSpendLabel => 'खर्च';

  @override
  String get statementDebitsLabel => 'डेबिट';

  @override
  String get statementTransactionsLabel => 'लेन-देन';

  @override
  String get feedbackBugReport => 'बग रिपोर्ट';

  @override
  String get feedbackFeatureRequest => 'नई सुविधा का अनुरोध';

  @override
  String get feedbackUiUxSuggestion => 'UI/UX सुझाव';

  @override
  String get feedbackGeneralFeedback => 'सामान्य प्रतिक्रिया';

  @override
  String get feedbackSyncCategory => 'सिंक';

  @override
  String get feedbackBalanceCategory => 'शेष राशि';

  @override
  String get feedbackTransactionsCategory => 'लेन-देन';

  @override
  String get feedbackInvestmentsCategory => 'निवेश';

  @override
  String get feedbackBillsCategory => 'बिल';

  @override
  String get feedbackAccountCategory => 'खाता';

  @override
  String get feedbackOtherCategory => 'अन्य';

  @override
  String get feedbackTitle => 'प्रतिक्रिया और सुविधा अनुरोध';

  @override
  String get feedbackHelpSupport => 'सहायता और समर्थन';

  @override
  String get feedbackTab => 'प्रतिक्रिया';

  @override
  String get feedbackHeading => 'MyMoney को बेहतर बनाने में मदद करें';

  @override
  String get feedbackPrivacyHint =>
      'आपकी प्रतिक्रिया केवल विकास टीम को दिखेगी और सुरक्षित रूप से सहेजी जाएगी।';

  @override
  String get feedbackTypeLabel => 'प्रतिक्रिया का प्रकार';

  @override
  String get feedbackOptionalRating => 'वैकल्पिक रेटिंग';

  @override
  String get feedbackOneStar => '1 स्टार';

  @override
  String feedbackStarCount(int count) {
    return '$count स्टार';
  }

  @override
  String get feedbackClear => 'साफ़ करें';

  @override
  String get feedbackTitleLabel => 'शीर्षक';

  @override
  String get feedbackShortTitleValidation =>
      'संक्षिप्त और स्पष्ट शीर्षक दर्ज करें।';

  @override
  String get feedbackDetailsLabel => 'विवरण';

  @override
  String get feedbackDetailsValidation => 'कम से कम 10 अक्षर लिखें।';

  @override
  String get feedbackAllowEmail => 'ईमेल से आगे संपर्क की अनुमति दें';

  @override
  String get feedbackEmailIncludedHint =>
      'आपका ईमेल इस प्रतिक्रिया के साथ निजी रूप से जोड़ा जाएगा।';

  @override
  String get feedbackEmailExcludedHint =>
      'आपके प्रोफ़ाइल का ईमेल शामिल नहीं होगा।';

  @override
  String get feedbackContactEmail => 'संपर्क ईमेल';

  @override
  String get feedbackEmailValidation => 'मान्य ईमेल पता दर्ज करें।';

  @override
  String get feedbackEmailPromptValidation =>
      'मान्य संपर्क ईमेल दर्ज करें या ईमेल फ़ॉलो-अप बंद करें।';

  @override
  String get feedbackSubmitting => 'जमा किया जा रहा है…';

  @override
  String get feedbackSubmitButton => 'प्रतिक्रिया जमा करें';

  @override
  String get feedbackThankYouSnack => 'धन्यवाद—आपकी प्रतिक्रिया जमा हो गई है।';

  @override
  String feedbackMaxIssuePoints(int count) {
    return 'हर टिकट में अधिकतम $count समस्या बिंदु जोड़ सकते हैं।';
  }

  @override
  String feedbackImageTooLarge(String size) {
    return '$size या उससे छोटी छवि चुनें।';
  }

  @override
  String get feedbackImageReadError => 'चुनी गई छवि पढ़ी नहीं जा सकी।';

  @override
  String get feedbackImagePickerError => 'छवि चयनकर्ता नहीं खुल सका।';

  @override
  String get feedbackNeedHelpHeading => 'MyMoney में सहायता चाहिए?';

  @override
  String feedbackSupportIntro(String email) {
    return 'समस्या को छोटे बिंदुओं में लिखें। आपका टिकट सुरक्षित रूप से सहेजकर $email पर भेजा जाएगा।';
  }

  @override
  String get feedbackIssueCategory => 'समस्या की श्रेणी';

  @override
  String get feedbackShortSubject => 'संक्षिप्त विषय';

  @override
  String get feedbackSubjectHint =>
      'उदा., UPI ट्रांसफ़र के बाद शेष राशि में अंतर';

  @override
  String get feedbackSubjectValidation =>
      'संक्षिप्त विषय दर्ज करें (कम से कम 3 अक्षर)।';

  @override
  String get feedbackIssueDetails => 'समस्या का विवरण (बिंदुओं में)';

  @override
  String get feedbackAddPoint => 'एक और बिंदु जोड़ें';

  @override
  String get feedbackFirstBulletHint =>
      'बताएँ कि क्या हुआ या आप क्या अपेक्षा कर रहे थे…';

  @override
  String get feedbackNextBulletHint =>
      'एक और विवरण या समस्या दोहराने का चरण जोड़ें…';

  @override
  String get feedbackIssuePointValidation =>
      'कम से कम एक समस्या विवरण बिंदु जोड़ें।';

  @override
  String get feedbackRemovePoint => 'बिंदु हटाएँ';

  @override
  String get feedbackNoSecretDiagnostics =>
      'डायग्नोस्टिक्स अपने-आप जुड़े (कोई गोपनीय जानकारी नहीं)';

  @override
  String get feedbackLocalProfile => 'स्थानीय प्रोफ़ाइल';

  @override
  String feedbackAccountVersionPlatform(
    String account,
    String version,
    String platform,
  ) {
    return 'खाता: $account • संस्करण: $version • प्लेटफ़ॉर्म: $platform';
  }

  @override
  String get feedbackSendingTicket => 'टिकट भेजा जा रहा है…';

  @override
  String get feedbackSendSupportQuery => 'सहायता अनुरोध भेजें';

  @override
  String feedbackAttachScreenshot(String size) {
    return 'वैकल्पिक स्क्रीनशॉट जोड़ें (अधिकतम $size)';
  }

  @override
  String get feedbackRemoveImage => 'छवि हटाएँ';

  @override
  String get feedbackSupportRequestLogged => 'सहायता अनुरोध दर्ज हुआ';

  @override
  String feedbackReferenceId(String reference) {
    return 'संदर्भ: $reference';
  }

  @override
  String get feedbackOpenEmailApp => 'ईमेल ऐप खोलें';

  @override
  String get feedbackCopyQuery => 'अनुरोध कॉपी करें';

  @override
  String get feedbackDone => 'पूरा';

  @override
  String get feedbackConfirmationThankYou =>
      'MyMoney को बेहतर बनाने में मदद के लिए धन्यवाद।';

  @override
  String get feedbackConfirmationSent =>
      'आपकी प्रतिक्रिया विकास टीम को सुरक्षित रूप से भेज दी गई है।';

  @override
  String feedbackSupportReady(String reference) {
    return 'सहायता अनुरोध $reference तैयार है।';
  }

  @override
  String feedbackEmailAppUnavailable(String email) {
    return 'ईमेल ऐप नहीं खुला। अनुरोध कॉपी करें या $email पर ईमेल करें।';
  }

  @override
  String feedbackEmailDirect(String email) {
    return 'ईमेल ऐप नहीं खुला। सीधे $email पर ईमेल करें।';
  }

  @override
  String get feedbackCopiedToClipboard =>
      'सहायता विवरण क्लिपबोर्ड पर कॉपी हुआ।';

  @override
  String feedbackSupportEmailSent(String reference, String email) {
    return 'सहायता टिकट $reference सहेजकर $email पर ईमेल किया गया।';
  }

  @override
  String feedbackSupportSaved(String reference, String email) {
    return 'सहायता टिकट $reference सहेजा गया। अधिक सहायता के लिए $email पर संपर्क करें।';
  }

  @override
  String feedbackSupportNeedsEmail(String reference, String email) {
    return 'टिकट $reference आपके ईमेल ऐप से $email पर भेजने के लिए तैयार है।';
  }

  @override
  String get statementImportNoRead => 'चुनी गई फ़ाइल पढ़ी नहीं जा सकी।';

  @override
  String get statementNoTransactions => 'कोई लेन-देन नहीं मिला';

  @override
  String statementNoValidRows(String fileName) {
    return '$fileName में मान्य तारीख और राशि वाली पंक्तियाँ नहीं मिलीं।';
  }

  @override
  String get statementWebScannedPdfTitle => 'स्कैन PDF OCR उपलब्ध नहीं हो सका';

  @override
  String get statementWebScannedPdfHint =>
      'यह PDF स्कैन की हुई या केवल इमेज वाली लगती है (कोई सेलेक्टेबल टेक्स्ट नहीं मिला), और ब्राउज़र OCR अभी लेन-देन नहीं निकाल सका (यह ऑफ़लाइन, ब्लॉक या कम कंट्रास्ट के कारण हो सकता है)। कृपया अपने बैंक या UPI ऐप से टेक्स्ट-सेलेक्टेबल PDF, .xlsx, .xls या .csv स्टेटमेंट डाउनलोड करें, या इस स्कैन की हुई PDF को MyMoney डेस्कटॉप/मोबाइल ऐप में इम्पोर्ट करें।';

  @override
  String get statementImportFileTooLarge =>
      'स्टेटमेंट फ़ाइल 20 MB या उससे छोटी होनी चाहिए।';

  @override
  String get statementImportError =>
      'स्टेटमेंट इम्पोर्ट नहीं हो सका। जाँचें कि फ़ाइल समर्थित PDF, Excel या CSV स्टेटमेंट है और फिर प्रयास करें।';

  @override
  String get statementChooseMode => 'स्टेटमेंट मोड चुनें';

  @override
  String statementImportStats(int count, String income, String expense) {
    return '$count लेन-देन पार्स हुए • अंदर +₹$income • बाहर −₹$expense';
  }

  @override
  String get statementAutoFeedMode => 'ऑटो फ़ीड';

  @override
  String get statementAutoFeedModeDescription =>
      'श्रेणियाँ स्मार्ट-सॉर्ट करें, डुप्लिकेट जाँचें, नकद / कार्ड / UPI चुनें और सीधे MyMoney में इम्पोर्ट करें।';

  @override
  String get statementAnalyseMode => 'विश्लेषण';

  @override
  String get statementAnalyseModeDescription =>
      'स्मार्ट-सॉर्ट की गई श्रेणियाँ देखें, चार्ट बनाएँ और शेष राशि बदले बिना PDF एक्सपोर्ट करें।';

  @override
  String get statementDoNothingMode => 'कुछ न करें';

  @override
  String get statementDoNothingModeDescription =>
      'लेन-देन इम्पोर्ट या विश्लेषण किए बिना यह फ़ाइल बंद करें।';

  @override
  String get statementReviewSmartCategories =>
      'स्मार्ट श्रेणियों की समीक्षा करें';

  @override
  String statementAutoSortedCount(int count) {
    return '$count ऑटो-सॉर्ट हुए';
  }

  @override
  String statementOtherCount(int count) {
    return '$count अन्य';
  }

  @override
  String get statementShowOnlyOther => 'केवल \'अन्य\' दिखाएँ';

  @override
  String get statementAllCategoriesAssigned =>
      'हर लेन-देन की एक विशिष्ट श्रेणी है!';

  @override
  String statementTransactionsReadyForAnalysis(int count) {
    return '$count लेन-देन विश्लेषण के लिए तैयार';
  }

  @override
  String get statementContinueAnalyse => 'विश्लेषण जारी रखें';

  @override
  String get statementReviewImport => 'स्टेटमेंट इम्पोर्ट की समीक्षा करें';

  @override
  String get statementDefaultAccount => 'डिफ़ॉल्ट खाता:';

  @override
  String statementParsedCount(int count) {
    return '$count पार्स हुए';
  }

  @override
  String statementReviewOtherCount(int count) {
    return '\'अन्य\' की समीक्षा ($count)';
  }

  @override
  String statementNewCount(int count) {
    return '$count नए';
  }

  @override
  String statementFlaggedDuplicatesCount(int count) {
    return '$count डुप्लिकेट चिह्नित';
  }

  @override
  String statementReplaceCount(int count) {
    return '$count बदलें';
  }

  @override
  String statementSkippedCount(int count) {
    return '$count छोड़े गए';
  }

  @override
  String get statementSkipAllDuplicates => 'सभी डुप्लिकेट छोड़ें';

  @override
  String get statementReplaceAllDuplicates => 'सभी डुप्लिकेट बदलें';

  @override
  String statementPossibleDuplicate(
    String match,
    String title,
    String date,
    String amount,
  ) {
    return 'संभावित डुप्लिकेट ($match): \"$title\" तारीख $date (₹$amount)';
  }

  @override
  String get statementExactDateMatch => 'सटीक तारीख';

  @override
  String get statementOneDayMatch => '±1 दिन का मिलान';

  @override
  String get statementSkip => 'छोड़ें';

  @override
  String get statementImportAnyway => 'फिर भी इम्पोर्ट करें';

  @override
  String get statementReplaceExisting => 'मौजूदा को बदलें';

  @override
  String statementSelectedToApply(int count) {
    return 'लागू करने के लिए $count चुने गए';
  }

  @override
  String statementNetBalanceEffect(String amount) {
    return 'शेष राशि पर शुद्ध प्रभाव: $amount';
  }

  @override
  String statementImportButton(int count) {
    return 'इम्पोर्ट ($count)';
  }

  @override
  String statementImportedSummary(int inserted, int replaced) {
    return '$inserted नए लेन-देन इम्पोर्ट हुए और $replaced डुप्लिकेट बदले गए।';
  }

  @override
  String statementImportRolledBack(String error) {
    return 'इम्पोर्ट विफल हुआ और बदलाव वापस ले लिए गए: $error';
  }

  @override
  String get statementEditTransactionTitle => 'लेन-देन का शीर्षक संपादित करें';

  @override
  String get statementTitleMerchant => 'शीर्षक / मर्चेंट';

  @override
  String get statementCategoryFood => 'खाना';

  @override
  String get statementCategoryGroceries => 'किराना';

  @override
  String get statementCategoryTravel => 'यात्रा';

  @override
  String get statementCategoryFuel => 'ईंधन';

  @override
  String get statementCategoryShopping => 'खरीदारी';

  @override
  String get statementCategoryBills => 'बिल';

  @override
  String get statementCategorySubscriptions => 'सब्सक्रिप्शन';

  @override
  String get statementCategoryEntertainment => 'मनोरंजन';

  @override
  String get statementCategoryHealth => 'स्वास्थ्य';

  @override
  String get statementCategoryEducation => 'शिक्षा';

  @override
  String get statementCategoryInvestment => 'निवेश';

  @override
  String get statementCategorySalary => 'वेतन';

  @override
  String get statementCategoryRefund => 'रिफ़ंड';

  @override
  String get statementCategoryWork => 'काम';

  @override
  String get statementCategoryTransfer => 'ट्रांसफ़र';

  @override
  String get statementCategoryPersonal => 'निजी';

  @override
  String get statementCategoryOther => 'अन्य';

  @override
  String get statementOk => 'ठीक है';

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
    return ' • वॉल्यूम $volume';
  }

  @override
  String get marketUnitGram => 'ग्राम';

  @override
  String get marketUnitKilogram => 'किग्रा';

  @override
  String get marketUnitShare => 'शेयर';

  @override
  String get marketUnit => 'इकाई';

  @override
  String get marketNoCopperSource => 'तांबे का बेंचमार्क स्रोत उपलब्ध नहीं है';

  @override
  String get marketCustomize => 'कस्टमाइज़ करें';

  @override
  String marketLastCandles(int count) {
    return 'आख़िरी $count';
  }

  @override
  String get marketIndicators => 'इंडिकेटर';

  @override
  String marketIndicatorsCount(int count) {
    return 'इंडिकेटर ($count)';
  }

  @override
  String get marketAssetGold => 'सोना (IBJA)';

  @override
  String get marketAssetSilver => 'चाँदी (IBJA)';

  @override
  String get marketAssetCopper => 'भौतिक तांबा (LME)';

  @override
  String get marketAssetEtfs => 'ETF (Groww लाइव)';

  @override
  String get marketAssetStocks => 'कस्टम शेयर (Groww लाइव)';

  @override
  String get marketLoadingHistorical =>
      'मुफ़्त डेटा स्रोतों से ऐतिहासिक भाव लोड हो रहे हैं…';

  @override
  String marketNoSavedHistory(String asset) {
    return 'इस अवधि के लिए $asset का सहेजा इतिहास उपलब्ध नहीं है।';
  }

  @override
  String marketFeedUnavailable(String error) {
    return 'डेटा फ़ीड उपलब्ध नहीं है और कोई सहेजा रिकॉर्ड नहीं मिला। $error';
  }

  @override
  String get marketNotEnoughGoldPurity =>
      'सोने की शुद्धता का पर्याप्त संरेखित डेटा नहीं है।';

  @override
  String marketPurityIndex(int index) {
    return 'शुद्धता सूचकांक ($index)';
  }

  @override
  String marketDatedPriceHistory(int count) {
    return 'तारीख़वार भाव इतिहास ($count रिकॉर्ड)';
  }

  @override
  String investmentSearchRates(String query) {
    return 'Market Watch में \"$query\" के भाव और ग्राफ़ खोजें';
  }

  @override
  String investmentMatchingHoldings(int matching, int total) {
    return '$total में से $matching मेल खाते';
  }

  @override
  String get investmentPortfolioEmpty => 'आपका पोर्टफोलियो खाली है';

  @override
  String get investmentNoMatchingHoldings => 'कोई मेल खाती होल्डिंग नहीं';

  @override
  String get investmentAddFirst => 'खरीद बटन से अपना पहला निवेश जोड़ें।';

  @override
  String get investmentTryAnotherSearch =>
      'कोई दूसरा शब्द खोजें या Market Watch देखें।';

  @override
  String get investmentActivityTitle => 'निवेश गतिविधि';

  @override
  String investmentEntriesCount(int count) {
    return '$count प्रविष्टियाँ';
  }

  @override
  String investmentMatchingCount(int count) {
    return '$count मेल खाते';
  }

  @override
  String get investmentNoActivity => 'अभी कोई निवेश गतिविधि नहीं';

  @override
  String get investmentNoMatchingActivity => 'कोई मेल खाती निवेश गतिविधि नहीं';

  @override
  String get investmentPurchasesAndSales =>
      'आपकी खरीद और बिक्री यहाँ दिखाई देंगी।';

  @override
  String get investmentClearOrAdjustSearch =>
      'खोज साफ़ करें या खोज शब्द बदलें।';

  @override
  String get investmentValuationDisclaimer =>
      'समर्थित संपत्तियों का वर्तमान मूल्य और अप्राप्त लाभ/हानि नवीनतम सहेजे गए बिक्री भाव पर आधारित है। मूल्य संकेतात्मक हैं और भाव की नवीनता पर निर्भर करते हैं; भाव स्रोत जुड़ने तक असमर्थित संपत्तियों का मूल्य नहीं दिखेगा।';

  @override
  String get investmentMarketCardTitle =>
      'आपकी निवेशित संपत्तियाँ • बाज़ार भाव';

  @override
  String get investmentMarketCardDescription =>
      'केवल सक्रिय होल्डिंग वाली संपत्तियों के भाव दिखाए जाते हैं। भारत के संकेतात्मक भाव प्रति ग्राम हैं और शहर-विशिष्ट नहीं हैं।';

  @override
  String get investmentFreshQuote => 'नया भाव';

  @override
  String get investmentDelayedQuote => 'विलंबित भाव';

  @override
  String get investmentSavedStaleQuote => 'सहेजा भाव • पुराना';

  @override
  String get investmentPriceUnavailable => 'भाव उपलब्ध नहीं';

  @override
  String investmentBuyUnit(String unit) {
    return 'खरीद / $unit';
  }

  @override
  String investmentSellUnit(String unit) {
    return 'बिक्री / $unit';
  }

  @override
  String investmentSourceUpdated(String source, String date) {
    return 'स्रोत: $source • अपडेट: $date';
  }

  @override
  String get investmentNoSavedQuote =>
      'अभी कोई बाज़ार भाव सहेजा नहीं गया। नवीनतम उपलब्ध भाव देखने के लिए Market Watch खोलें।';

  @override
  String get investmentPortfolioSubtitle =>
      'होल्डिंग, म्यूचुअल फ़ंड / CAS और XIRR (कुल शेष से अलग)।';

  @override
  String get investmentMarketWatchSubtitle =>
      'मौजूदा भाव और 24 घंटे का बदलाव — सरल उद्धरण।';

  @override
  String get investmentAnalyticalGraphsSubtitle =>
      'ऐतिहासिक भाव चार्ट, ट्रेंड ग्राफ़ और तुलनात्मक दृश्य।';

  @override
  String get investmentGoldAssetType => 'सोना';

  @override
  String get investmentSilverAssetType => 'चाँदी';

  @override
  String get investmentBuyLabel => 'खरीदें';

  @override
  String get investmentSellLabel => 'बेचें';

  @override
  String get investmentCurrentLabel => 'मौजूदा';

  @override
  String get investmentInvestedLabel => 'निवेशित';

  @override
  String get investmentUnvaluedLabel => 'मूल्यांकन नहीं';

  @override
  String get investmentGainLossLabel => 'लाभ / हानि';

  @override
  String investmentUndoDeleted(String asset) {
    return '\"$asset\" हटाया गया';
  }

  @override
  String get investmentStocksAssetType => 'शेयर';

  @override
  String get investmentMutualFundsAssetType => 'म्यूचुअल फ़ंड';

  @override
  String get investmentOtherAssetType => 'अन्य';

  @override
  String get investmentBuyFormTitle => 'निवेश खरीदें';

  @override
  String get investmentSellFormTitle => 'निवेश बेचें';

  @override
  String get investmentStockNameHint => 'उदा. Reliance Industries, Tata Motors';

  @override
  String get investmentFundNameHint =>
      'उदा. Parag Parikh Flexi Cap, SBI Nifty 50';

  @override
  String get investmentOtherNameHint =>
      'उदा. NIFTYBEES ETF, Fixed Deposit, PPF';

  @override
  String get investmentMetalNameHint => 'उदा. 24K सोना, शुद्ध चाँदी';

  @override
  String get investmentFundCodeHint => 'उदा. 122639 या ऊपर फ़ंड नाम खोजें';

  @override
  String get investmentSymbolHint => 'उदा. RELIANCE, NIFTYBEES';

  @override
  String get investmentEnterAssetName => 'संपत्ति का नाम दर्ज करें';

  @override
  String get investmentFetchRate => 'भाव प्राप्त करें';

  @override
  String investmentAmfiSchemeCode(String code) {
    return 'AMFI स्कीम कोड: $code';
  }

  @override
  String investmentAvailableQuantity(String quantity, String unit) {
    return 'उपलब्ध: $quantity $unit';
  }

  @override
  String get investmentEnterTotalInvested =>
      'कुल निवेश की गई ₹ राशि सीधे दर्ज करें';

  @override
  String get investmentAmountBasedEntry =>
      'राशि-आधारित प्रविष्टि: कुल निवेशित ₹ दर्ज करें। भाव डिफ़ॉल्ट रूप से ₹1 है।';

  @override
  String get investmentValidInvestedAmount => 'मान्य निवेश राशि दर्ज करें';

  @override
  String get investmentValidQuantity => 'मान्य मात्रा दर्ज करें';

  @override
  String get investmentSilverBenchmark =>
      'चाँदी का बेंचमार्क: 999 शुद्धता (प्रति ग्राम)।';

  @override
  String get investmentAmountUnit => 'राशि (₹ निवेश)';

  @override
  String investmentSavedSideQuote(String side, String date, String source) {
    return 'सहेजा $side भाव • $date • $source।';
  }

  @override
  String investmentLiveSideQuoteNoDate(String side, String source) {
    return 'लाइव $side भाव • $source।';
  }

  @override
  String investmentLiveSideQuote(
    String side,
    String date,
    String source,
    String status,
  ) {
    return 'लाइव $side भाव • $date • $source • $status।';
  }

  @override
  String investmentMarketClosedRate(
    String requested,
    String purity,
    String date,
    String source,
  ) {
    return '$requested को बाज़ार बंद था; नवीनतम प्रकाशित IBJA $purity भाव ($date • $source) उपयोग किया जा रहा है।';
  }

  @override
  String investmentAutoFetchedBenchmark(
    String purity,
    String date,
    String source,
  ) {
    return 'IBJA $purity भाव अपने-आप लिया • $date • $source।';
  }

  @override
  String investmentNoIbjaNearby(String date) {
    return '$date के आसपास कोई IBJA भाव प्रकाशित नहीं हुआ। वास्तविक लेन-देन का भाव मैन्युअल दर्ज करें।';
  }

  @override
  String investmentRateLookupUnavailable(String error) {
    return 'भाव अपने-आप नहीं मिल सका। लेन-देन का भाव मैन्युअल दर्ज करें। ($error)';
  }

  @override
  String investmentFetchingHistoricalRate(String side, String date) {
    return '$date के लिए $side भाव प्राप्त हो रहा है…';
  }

  @override
  String investmentFetchingGrowwRate(String symbol, String date) {
    return '$date को \"$symbol\" का Groww भाव प्राप्त हो रहा है…';
  }

  @override
  String investmentNoStockCloseNearby(String date, String symbol) {
    return '$date के आसपास \"$symbol\" का बंद भाव नहीं मिला। भाव मैन्युअल दर्ज करें।';
  }

  @override
  String get investmentEnterStockOrName =>
      'तारीख़ के अनुसार भाव पाने के लिए शेयर प्रतीक या नाम (उदा. RELIANCE, TCS, Tata Motors) दर्ज करें।';

  @override
  String investmentMarketClosedStockRate(
    String requested,
    String date,
    String source,
  ) {
    return '$requested को बाज़ार बंद था; नवीनतम ट्रेडिंग बंद भाव ($date • $source) उपयोग किया जा रहा है।';
  }

  @override
  String investmentAutoFetchedStockRate(
    String symbol,
    String date,
    String source,
  ) {
    return '$symbol का भाव अपने-आप लिया • $date • $source।';
  }

  @override
  String investmentStockFetchError(String symbol, String error) {
    return '\"$symbol\" का शेयर भाव नहीं मिल सका: $error';
  }

  @override
  String investmentFetchingAmfiNav(String fund, String date) {
    return '$date को \"$fund\" का AMFI NAV प्राप्त हो रहा है…';
  }

  @override
  String investmentNoNavNearby(String date, String fund) {
    return '$date के आसपास \"$fund\" का NAV नहीं मिला। NAV दर्ज करें या इकाई Amt. चुनें।';
  }

  @override
  String get investmentSearchMutualFundOrCode =>
      'तारीख़ के अनुसार NAV पाने के लिए म्यूचुअल फ़ंड स्कीम का नाम या AMFI कोड खोजें।';

  @override
  String investmentMarketClosedNav(
    String requested,
    String date,
    String source,
  ) {
    return '$requested को NAV प्रकाशित नहीं हुआ; नवीनतम NAV ($date • $source) उपयोग किया जा रहा है।';
  }

  @override
  String investmentAutoFetchedNav(String date, String source) {
    return 'AMFI NAV अपने-आप लिया • $date • $source।';
  }

  @override
  String investmentFundNavError(String error) {
    return 'म्यूचुअल फ़ंड NAV नहीं मिल सका: $error';
  }

  @override
  String searchAccountBalance(String currency, String balance) {
    return 'खाता शेष: $currency$balance';
  }

  @override
  String searchHoldingDetails(
    String assetType,
    String quantity,
    String currency,
    String amount,
  ) {
    return 'होल्डिंग ($assetType) • मात्रा $quantity • निवेशित $currency$amount';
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
    return '$symbol वॉचलिस्ट से हटाया गया';
  }

  @override
  String get transactionSaveTransaction => 'लेन-देन सहेजें';

  @override
  String get transactionSaving => 'सहेजा जा रहा है…';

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
  String get transactionBankType => 'बैंक';

  @override
  String get statementNoTransactionsSelected =>
      'इम्पोर्ट करने के लिए कोई लेन-देन नहीं चुना।';

  @override
  String get transactionChooseDifferentAccounts =>
      'ट्रांसफ़र के लिए दो अलग-अलग खाते या कार्ड चुनें।';

  @override
  String get transactionAddTitle => 'लेन-देन जोड़ें';

  @override
  String get transactionScanBill => 'बिल स्कैन करें';

  @override
  String get transactionExpenseMode => 'खर्च';

  @override
  String get transactionIncomeMode => 'आय';

  @override
  String get transactionTransferMode => 'ट्रांसफ़र';

  @override
  String get transactionEmergencyMode => 'आपातकाल';

  @override
  String get transactionTransferDisclaimer =>
      'नकद, कार्ड और बैंक/UPI खातों के बीच धन भेजें; कुल शेष, कुल आय या कुल खर्च प्रभावित नहीं होंगे।';

  @override
  String get transactionTwoAccountsRequired =>
      'ट्रांसफ़र दर्ज करने के लिए कम से कम दो खाते या कार्ड बनाएँ।';

  @override
  String get emergencyConfirmPayment => 'आपातकालीन भुगतान की पुष्टि करें';

  @override
  String get emergencyConfirmUpdate => 'आपातकालीन अपडेट की पुष्टि करें';

  @override
  String get emergencyUpdateAction => 'अपडेट करें';

  @override
  String get emergencyConfirmAndSave => 'पुष्टि करें और सहेजें';

  @override
  String get emergencyConfirmAndUpdate => 'पुष्टि करें और अपडेट करें';

  @override
  String get emergencySaveAction => 'आपातकालीन भुगतान सहेजें';

  @override
  String get emergencySavingStatus => 'सहेजा जा रहा है…';

  @override
  String get emergencyUpdatingStatus => 'अपडेट हो रहा है…';

  @override
  String get emergencyAddTitle => 'आपातकालीन भुगतान जोड़ें';

  @override
  String get emergencyEditTitle => 'आपातकालीन भुगतान संपादित करें';

  @override
  String get emergencyDescription =>
      'चुने गए खाते से राशि कटेगी, कारण आवश्यक है और यह सामान्य बजट खर्च में शामिल नहीं होगा।';

  @override
  String get emergencyValidation =>
      'विवरण, मान्य राशि और आपातकालीन कारण दर्ज करें।';

  @override
  String get transferBetweenAccountsTitle => 'खातों के बीच ट्रांसफ़र';

  @override
  String get transferDescription =>
      'नकद, कार्ड और बैंक/UPI खातों के बीच धन भेजें; कुल शेष नहीं बदलेगा और खर्च नहीं बढ़ेगा।';

  @override
  String get transferNoteHintExample => 'उदा. ATM निकासी, UPI टॉप-अप';

  @override
  String get transferInProgress => 'ट्रांसफ़र हो रहा है...';

  @override
  String get transferConfirm => 'ट्रांसफ़र की पुष्टि करें';

  @override
  String refundUpdatedRate(String rate, String source) {
    return 'संदर्भ दर अपडेट हुई: $rate% प्रति वर्ष ($source)';
  }

  @override
  String refundUsingRateFallback(String rate, String source) {
    return 'सार्वजनिक स्रोत उपलब्ध नहीं; $rate% प्रति वर्ष ($source) का उपयोग हो रहा है';
  }

  @override
  String refundExpectedAmountCurrency(String currency) {
    return 'अपेक्षित रिफ़ंड ($currency)';
  }

  @override
  String refundActualReceivedCurrency(String currency) {
    return 'वास्तव में प्राप्त ($currency)';
  }

  @override
  String refundAccountOption(String name, String type) {
    return '$name ($type)';
  }

  @override
  String refundEtaDate(String date) {
    return 'अनुमानित तारीख: $date';
  }

  @override
  String refundDefaultEtaDays(int days) {
    return 'डिफ़ॉल्ट अनुमान: $days दिन';
  }

  @override
  String refundOverdueCount(int count) {
    return '$count अतिदेय';
  }

  @override
  String refundNoDuplicatesMonth(String month) {
    return '$month में कोई डुप्लिकेट कटौती दर्ज नहीं है। एक ही UTR वाले PhonePe/GPay और बैंक SMS अलर्ट अपने-आप मर्ज होते हैं; वास्तविक दोहरी कटौती यहाँ दिखेगी।';
  }

  @override
  String get refundDuplicateEvents => 'डुप्लिकेट घटनाएँ';

  @override
  String refundExtraChargeCount(int count) {
    return '$count अतिरिक्त शुल्क';
  }

  @override
  String get refundExtraDeducted => 'अतिरिक्त कटौती';

  @override
  String get refundThisMonth => 'इस महीने';

  @override
  String get refundRefundReceived => 'रिफ़ंड प्राप्त';

  @override
  String refundSettledCount(int count) {
    return '$count निपटाए गए';
  }

  @override
  String get refundPendingRefund => 'लंबित रिफ़ंड';

  @override
  String refundPendingCountEta(int count, String eta) {
    return '$count लंबित • $eta';
  }

  @override
  String refundReferenceRate(String rate) {
    return 'संदर्भ ब्याज दर: $rate% प्रति वर्ष';
  }

  @override
  String refundDefaultBenchmarkAsOf(String date) {
    return 'संकेतात्मक डिफ़ॉल्ट दर (6.00% प्रति वर्ष, बदल सकते हैं) • तारीख़ $date';
  }

  @override
  String refundSourceAsOf(String source, String date) {
    return '$source • तारीख़ $date';
  }

  @override
  String refundStatusExpectedBy(String date, int days) {
    return '$date तक अपेक्षित ($days दिन अतिदेय)';
  }

  @override
  String refundExpectedEta(String date) {
    return 'अनुमानित प्राप्ति: $date';
  }

  @override
  String refundUtr(String reference) {
    return 'UTR: $reference';
  }

  @override
  String refundDaysBlocked(int days) {
    return '$days दिन';
  }

  @override
  String refundInterestAtRate(String rate) {
    return 'अनुमानित ब्याज ($rate%)';
  }

  @override
  String get refundRateExplanation =>
      'धन रुका होने के दौरान अवसर ब्याज का अनुमान लगाने के लिए ही उपयोग होता है। केवल जानकारी के लिए।';

  @override
  String get refundReceivedStatus => 'प्राप्त';

  @override
  String get refundPendingStatus => 'लंबित';

  @override
  String get refundRecoveredDuplicate => 'डुप्लिकेट शुल्क वापस मिला';

  @override
  String get refundNoEntriesTitle => 'अभी कोई रिफ़ंड प्रविष्टि नहीं';

  @override
  String get refundNoEntriesDescription =>
      'रुके दिन और ब्याज प्रभाव ट्रैक करने के लिए बैंक की दोहरी कटौती, रद्द ऑनलाइन ऑर्डर या देर से आए सेटलमेंट दर्ज करें।';

  @override
  String get refundDaysBlockedLabel => 'रुके दिन';

  @override
  String get refundBlockedDateLabel => 'रुकने की तारीख़';

  @override
  String get refundExpectedRefundLabel => 'अपेक्षित रिफ़ंड';

  @override
  String get refundFinalExpectedLabel => 'अंतिम अपेक्षित राशि';

  @override
  String get refundReceivedDateLabel => 'प्राप्ति की तारीख़';

  @override
  String get refundActualReceivedLabel => 'वास्तव में प्राप्त';

  @override
  String get refundDifferenceLabel => 'अंतर';

  @override
  String refundRateBasis(String source) {
    return 'दर का आधार: $source';
  }

  @override
  String refundNote(String note) {
    return 'नोट: $note';
  }

  @override
  String get marketChartsLiveCandlesTitle => 'मार्केट चार्ट और लाइव कैंडल';

  @override
  String get marketVisibleGraphSeries => 'दिखने वाले ग्राफ़ और सीरीज़';

  @override
  String get marketLiveBadge => 'लाइव';

  @override
  String get marketDailyBenchmarkHint =>
      'दैनिक बेंचमार्क फ़ीड रोज़ का सेटलमेंट भाव देता है (इंट्राडे O/H/L नहीं)।';

  @override
  String get marketOpenGoldLiveCandles => '1D लाइव कैंडल खोलें (GOLDBEES.NS)';

  @override
  String get marketOpenSilverLiveCandles =>
      '1D लाइव कैंडल खोलें (SILVERBEES.NS)';

  @override
  String get marketOhlLabel => 'O / H';

  @override
  String get marketLcLabel => 'L / C';

  @override
  String get marketPriceLabel => 'भाव';

  @override
  String get refundTotalExpected => 'कुल अपेक्षित रिफ़ंड';

  @override
  String get refundTotalTimeBlocked => 'कुल रुके दिन';

  @override
  String get refundTotalReceived => 'कुल प्राप्त रिफ़ंड';

  @override
  String get refundTotalEstimatedInterest => 'कुल अनुमानित ब्याज';

  @override
  String get refundNetDifference => 'शुद्ध अंतर';

  @override
  String refundPendingSettled(int pending, int received) {
    return '$pending लंबित • $received निपटाए गए';
  }

  @override
  String refundAcrossTrackerEntries(int count) {
    return '$count ट्रैकर प्रविष्टियों में';
  }

  @override
  String get refundInformationalUnlessLogged =>
      'लॉग करने तक केवल जानकारी के लिए';

  @override
  String get refundInstitutionOpportunityCost => 'संस्था की अवसर लागत';

  @override
  String get refundActualVsExpectedInterest => 'वास्तविक बनाम अपेक्षित + ब्याज';

  @override
  String get authCloseAccountForm => 'खाता फ़ॉर्म बंद करें';

  @override
  String get authCreateAnotherAccount => 'एक और खाता बनाएँ';

  @override
  String get authAddExistingAccount => 'मौजूदा खाता जोड़ें';

  @override
  String get widgetThemeEmerald => 'एमराल्ड';

  @override
  String get widgetThemeMidnight => 'मिडनाइट';

  @override
  String get widgetThemeMinimalWhite => 'मिनिमल व्हाइट';

  @override
  String get widgetThemeAmber => 'एम्बर';

  @override
  String get widgetThemeOcean => 'ओशन';

  @override
  String get widgetPresetEmeraldAurora => 'एमराल्ड ऑरोरा';

  @override
  String get widgetPresetSunsetMesh => 'सनसेट मेश';

  @override
  String get widgetPresetMinimalSlate => 'मिनिमल स्लेट';

  @override
  String get widgetPresetNightHorizon => 'नाइट होराइज़न';

  @override
  String couldNotRefreshWidgets(String error) {
    return 'विजेट रीफ़्रेश नहीं हो सके: $error';
  }

  @override
  String get widgetDirectPinUnsupported =>
      'आपका लॉन्चर सीधे विजेट पिन करने का समर्थन नहीं करता। होम स्क्रीन पर देर तक दबाएँ और विजेट में MyMoney चुनें।';

  @override
  String get confirmWidgetPinPrompt =>
      'अपने Android होम स्क्रीन पर विजेट पिन करने के संदेश की पुष्टि करें।';

  @override
  String get couldNotOpenWidgetPinPrompt =>
      'विजेट पिन करने का संदेश नहीं खुला। लॉन्चर के विजेट पिकर से MyMoney जोड़ें।';

  @override
  String widgetPinFailed(String error) {
    return 'विजेट पिन नहीं हो सका: $error';
  }

  @override
  String get iosWidgetGuideStepOne =>
      'iOS होम स्क्रीन के खाली हिस्से को तब तक दबाएँ जब तक आइकन हिलने न लगें।';

  @override
  String get iosWidgetGuideStepTwo =>
      'Edit (या ऊपर बाईं ओर +) पर टैप करें, फिर Add Widget चुनें।';

  @override
  String get iosWidgetGuideStepThree =>
      'MyMoney खोजें, पसंदीदा विजेट आकार चुनें और Add Widget पर टैप करें।';

  @override
  String get macWidgetGuideTitle => 'macOS मेनू बार और विजेट';

  @override
  String get macWidgetGuideStepOne =>
      'तुरंत बैलेंस और क्विक ऐक्शन के लिए macOS मेनू बार में MyMoney M आइकन देखें।';

  @override
  String get macWidgetGuideStepTwo =>
      'डेस्कटॉप विजेट जोड़ने के लिए डेस्कटॉप पर दायाँ-क्लिक करें, Edit Widgets चुनें और MyMoney खोजें।';

  @override
  String get windowsWidgetGuideTitle => 'Windows ट्रे क्विक ऐक्सेस';

  @override
  String get windowsWidgetGuideStepOne =>
      'Windows System Tray में (घड़ी के पास) MyMoney M आइकन देखें।';

  @override
  String get windowsWidgetGuideStepTwo =>
      'खर्च, आय, मार्केट या कैलकुलेटर खोलने के लिए ट्रे आइकन पर दायाँ-क्लिक करें।';

  @override
  String get pinWidgetToHomeScreen => 'होम स्क्रीन पर विजेट पिन करें';

  @override
  String get quickAccessDesktopWidgets => 'क्विक ऐक्सेस और डेस्कटॉप विजेट';

  @override
  String get androidWidgetCardDescription =>
      'MyMoney विजेट चुनें और उसे सीधे Android होम स्क्रीन पर पिन करें।';

  @override
  String get iosWidgetCardDescription =>
      'iOS होम स्क्रीन पर MyMoney विजेट रखने और तुरंत डेटा सिंक करने के लिए 3 चरणों का पालन करें।';

  @override
  String get desktopWidgetCardDescription =>
      'मेनू बार या System Tray से MyMoney बैलेंस और क्विक ऐक्शन आसानी से खोलें।';

  @override
  String get addToHomeScreen => 'होम स्क्रीन पर जोड़ें';

  @override
  String get showSetupGuide => 'सेटअप गाइड दिखाएँ';

  @override
  String get widgetNotSyncedYet => 'अभी तक सिंक नहीं हुआ';

  @override
  String get showBalanceLabel => 'बैलेंस दिखाएँ';

  @override
  String get hideBalanceLabel => 'बैलेंस छिपाएँ';

  @override
  String widgetSyncedAt(String date, String time) {
    return '$date को $time बजे';
  }

  @override
  String get syncingLabel => 'सिंक हो रहा है…';

  @override
  String get refreshLabel => 'रीफ़्रेश';

  @override
  String get transferLabel => 'ट्रांसफ़र';

  @override
  String get marketsLabel => 'मार्केट';

  @override
  String get analyticsLabel => 'विश्लेषण';

  @override
  String get calculatorLabel => 'कैलकुलेटर';

  @override
  String get savingsLabel => 'बचत';

  @override
  String get expenseAbbreviation => '− खर्च';

  @override
  String get incomeAbbreviation => '+ आय';

  @override
  String get calculatorAbbreviation => 'गणना';

  @override
  String get widgetPlatformAvailability =>
      '• Android: 4 होम स्क्रीन विजेट (क्विक बैलेंस, मासिक सारांश, मार्केट दरें, हाल के लेन-देन)।\n• iOS और macOS: होम स्क्रीन और डेस्कटॉप विजेट नवीनतम बैलेंस और थीम के साथ अपने-आप सिंक होते हैं।\n• Windows: बैलेंस, आय/खर्च जोड़ने, मार्केट और कैलकुलेटर के लिए System Tray क्विक ऐक्सेस मेनू।';

  @override
  String get settingsSavedCloudSyncUnavailable =>
      'इस डिवाइस पर सहेजा गया; क्लाउड सेटिंग सिंक अभी उपलब्ध नहीं है।';

  @override
  String get notSetLabel => 'सेट नहीं है';

  @override
  String get phoneVerified => 'फ़ोन सत्यापित';

  @override
  String get verifyPhone => 'फ़ोन सत्यापित करें';

  @override
  String get linkPhone => 'फ़ोन लिंक करें';

  @override
  String get emailVerified => 'ईमेल सत्यापित';

  @override
  String get verifyEmail => 'ईमेल सत्यापित करें';

  @override
  String get dateOfBirthLabel => 'जन्मतिथि';

  @override
  String accountAgeYears(int age) {
    String _temp0 = intl.Intl.pluralLogic(
      age,
      locale: localeName,
      other: '$age वर्ष',
      one: '$age वर्ष',
    );
    return '$_temp0';
  }

  @override
  String get phoneNumberOptional => 'फ़ोन नंबर (वैकल्पिक)';

  @override
  String get notLinkedLabel => 'लिंक नहीं है';

  @override
  String get checkingSecuritySettings => 'सुरक्षा सेटिंग जाँची जा रही हैं…';

  @override
  String get optionalTwoFactorAuthentication => 'वैकल्पिक दो-चरणीय प्रमाणीकरण';

  @override
  String get authenticatorAppEnabledDescription =>
      'चालू · आपका ऑथेंटिकेटर ऐप इस खाते को सुरक्षित रखता है';

  @override
  String get appLockEnabledDescription =>
      'ऐप खुलने और फिर सक्रिय होने पर बायोमेट्रिक या डिवाइस लॉक से सुरक्षित';

  @override
  String get appLockEnableDescription =>
      'फ़िंगरप्रिंट, Face ID, Touch ID या डिवाइस लॉक आवश्यक करें';

  @override
  String get appLockSupportedDescription =>
      'स्क्रीन लॉक वाले Android और macOS डिवाइस पर उपलब्ध';

  @override
  String get cloudSyncDisabledByAdminDescription =>
      'एडमिन ने Cloud Sync बंद किया है। आपका डेटा इस डिवाइस पर सुरक्षित है।';

  @override
  String get cloudSyncLocalStandby =>
      'इस डिवाइस पर स्थानीय रूप से सहेजा गया · क्लाउड सिंक तैयार है';

  @override
  String get verifyEmailForCloudSync =>
      'macOS, Android और Web पर सिंक करने के लिए ऊपर अपना ईमेल सत्यापित करें';

  @override
  String cloudChangesReadyToSync(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव डिवाइसों पर सिंक के लिए तैयार',
      one: '$count बदलाव डिवाइसों पर सिंक के लिए तैयार',
    );
    return '$_temp0';
  }

  @override
  String get cloudSyncReadyAcrossDevices =>
      'macOS, Android और Web पर सिंक के लिए तैयार';

  @override
  String get cloudSyncComplete => 'क्लाउड सिंक पूरा हुआ';

  @override
  String get disabledByAdminLabel => 'एडमिन ने बंद किया';

  @override
  String get syncNowLabel => 'अभी सिंक करें';

  @override
  String get ageAutoCalculatedFromDob => 'जन्मतिथि से अपने-आप गणना की गई';

  @override
  String get setDateOfBirth => 'जन्मतिथि सेट करें';

  @override
  String phoneNumberWithCountry(String countryCode) {
    return 'फ़ोन नंबर (वैकल्पिक, $countryCode)';
  }

  @override
  String couldNotSaveProfile(String error) {
    return 'प्रोफ़ाइल सहेजी नहीं जा सकी: $error';
  }

  @override
  String marketDateAtTime(String date, String time) {
    return '$date, $time बजे';
  }

  @override
  String get marketYahooCopperSource => 'Yahoo Finance HG=F कॉपर फ़्यूचर्स';

  @override
  String get marketWestmetallCopperSource => 'Westmetall LME कॉपर कैश';

  @override
  String get indicatorSmaDescription => '20-अवधि साधारण मूविंग एवरेज';

  @override
  String get indicatorEmaFastDescription =>
      '9-अवधि एक्सपोनेंशियल मूविंग एवरेज (तेज़ रुझान)';

  @override
  String get indicatorEmaMediumDescription =>
      '20-अवधि एक्सपोनेंशियल मूविंग एवरेज (मध्यम रुझान)';

  @override
  String get indicatorBollingerDescription =>
      'बोलिंगर बैंड (20 SMA ± 2σ अस्थिरता सीमा)';

  @override
  String get indicatorVwapDescription => 'वॉल्यूम-वेटेड औसत मूल्य';

  @override
  String get indicatorRsiDescription =>
      'रिलेटिव स्ट्रेंथ इंडेक्स (14) मोमेंटम ऑसिलेटर';

  @override
  String get indicatorMacdDescription =>
      'मूविंग एवरेज कन्वर्जेन्स डाइवर्जेन्स (12, 26, 9)';

  @override
  String get marketLowLabel => 'न्यूनतम';

  @override
  String get marketHighLabel => 'अधिकतम';

  @override
  String get marketAverageLabel => 'औसत';

  @override
  String get marketChangeLabel => 'बदलाव';

  @override
  String get marketRecordsLabel => 'रिकॉर्ड';

  @override
  String get marketAverageChartHint =>
      'हरा ≥ औसत • लाल < औसत • ज़ूम करने के लिए पिंच या व्हील करें';

  @override
  String get marketIntradayMovementTitle => 'इंट्राडे / चरण प्रतिशत बदलाव';

  @override
  String get marketDailyMovementTitle => 'दैनिक प्रतिशत बदलाव';

  @override
  String marketMovementSummary(String average, String best, String worst) {
    return 'औसत $average • सर्वश्रेष्ठ $best • सबसे कम $worst';
  }

  @override
  String get marketMoveLabel => 'बदलाव';

  @override
  String marketOverallWeeklyAverage(String value) {
    return 'कुल साप्ताहिक औसत ₹$value';
  }

  @override
  String marketHistogramRecordCount(int count) {
    return 'मूल्य श्रेणियों में कुल $count रिकॉर्ड';
  }

  @override
  String marketBandLabel(int index) {
    return 'श्रेणी $index';
  }

  @override
  String get marketFrequencyLabel => 'आवृत्ति';

  @override
  String get marketStockComparisonTitle =>
      'शेयर बनाम सोना/चाँदी/तांबा प्रदर्शन (100 पर आधारित)';

  @override
  String get marketAssetComparisonTitle =>
      'सोना बनाम चाँदी बनाम तांबा प्रदर्शन (100 पर आधारित)';

  @override
  String marketCopperSource(String source) {
    return 'तांबे का स्रोत: $source';
  }

  @override
  String marketAlignedPoint(int index) {
    return 'संरेखित बिंदु $index';
  }

  @override
  String marketGoldPurityLabel(String purity) {
    return 'सोना $purity';
  }

  @override
  String get marketCopperLmeLabel => 'कॉपर LME';

  @override
  String marketStockSymbolLabel(String symbol) {
    return 'शेयर $symbol';
  }

  @override
  String get authWelcomeHeroTitle => 'MyMoney में आपका स्वागत है';

  @override
  String get authWelcomeHeroDescription =>
      'हर रुपये का हिसाब रखें, बेहतर योजना बनाएँ और अपने पैसे पर नियंत्रण रखें — सब कुछ एक सरल और साफ़ जगह पर।';

  @override
  String get authCashCardUpi => 'नकद + कार्ड + UPI';

  @override
  String get authKeyLockTwoFactor => 'की-लॉक 2FA';

  @override
  String get authPerUserVaults => 'हर उपयोगकर्ता का अलग वॉल्ट';

  @override
  String get authGetStarted => 'शुरू करें';

  @override
  String get authChooseHowToEnter => 'आगे बढ़ने का तरीका चुनें';

  @override
  String get authChooseHowToEnterDescription =>
      'जहाँ छोड़ा था वहीं से शुरू करने के लिए साइन इन करें, या अलग एन्क्रिप्टेड प्रोफ़ाइल बनाएँ।';

  @override
  String authUnlockRememberedAccount(String username) {
    return 'पासवर्ड से @$username अनलॉक करें';
  }

  @override
  String get authSwitchAccountAnotherUser =>
      'खाता बदलें / दूसरे उपयोगकर्ता से साइन इन करें';

  @override
  String get authLoginExistingAccount => 'मौजूदा खाते में लॉग इन करें';

  @override
  String get authCreateNewAccount => 'नया खाता बनाएँ';

  @override
  String get authLocalProfilesDevice => 'इस डिवाइस की स्थानीय प्रोफ़ाइलें';

  @override
  String authLastSignedIn(String name) {
    return 'पिछली बार साइन इन · $name';
  }

  @override
  String authPasswordRequiredOnLaunch(String username) {
    return '@$username · खोलते समय पासवर्ड ज़रूरी';
  }

  @override
  String get authMoneyMadeClear => 'पैसों का हिसाब, साफ़-साफ़';

  @override
  String get authWelcomeBack => 'वापस\nस्वागत है!';

  @override
  String get authWelcomeBackDescription =>
      'वापस साइन इन करें और देखें कि आपका पैसा क्या कर रहा है।';

  @override
  String get authYourMoneyYourWay => 'आपका पैसा, आपकी पसंद';

  @override
  String get authWelcomeRegister => 'स्वागत है!';

  @override
  String get authWelcomeRegisterDescription =>
      'मौजूदा खर्चों से शुरू करें। हर प्रविष्टि से अपने पैसों की साफ़ तस्वीर बनाएँ।';

  @override
  String get authBackToWelcome => 'स्वागत पृष्ठ पर वापस जाएँ';

  @override
  String get authWelcome => 'स्वागत';

  @override
  String get authMemberAccess => 'सदस्य प्रवेश';

  @override
  String get authSignIn => 'साइन इन';

  @override
  String get authUsernameOrEmail => 'उपयोगकर्ता नाम या ईमेल';

  @override
  String get authPassword => 'पासवर्ड';

  @override
  String get authSigningIn => 'साइन इन हो रहा है…';

  @override
  String get authTryOtherWays => 'दूसरे तरीके आज़माएँ';

  @override
  String get authForgotPassword => 'पासवर्ड भूल गए';

  @override
  String get authLoginUsingPasskey => 'पासकी से लॉग इन करें';

  @override
  String get authDontHaveAccount => 'खाता नहीं है?';

  @override
  String get authSignUp => 'साइन अप';

  @override
  String get authNewMembership => 'नई सदस्यता';

  @override
  String get authCreateAccount => 'खाता बनाएँ';

  @override
  String get authUsername => 'उपयोगकर्ता नाम';

  @override
  String get authAgeCalculatedFromDob => 'जन्मतिथि से उम्र अपने-आप तय होगी';

  @override
  String get authDateOfBirth => 'जन्मतिथि';

  @override
  String get authTapToSelectDateOfBirth => 'जन्मतिथि चुनने के लिए टैप करें';

  @override
  String get authConfirmPassword => 'पासवर्ड की पुष्टि करें';

  @override
  String get authGoalNotesOptional => 'वित्तीय लक्ष्य / नोट (वैकल्पिक)';

  @override
  String get authTermsAgreementIntro => 'मैंने पढ़ा है और सहमत हूँ: ';

  @override
  String get authTermsAndConditions => 'नियम और शर्तें';

  @override
  String get authCreatingAccount => 'खाता बनाया जा रहा है…';

  @override
  String get authAlreadyHaveAccount => 'पहले से खाता है?';

  @override
  String get authShowPassword => 'पासवर्ड दिखाएँ';

  @override
  String get authHidePassword => 'पासवर्ड छिपाएँ';

  @override
  String get authEmailVerificationRequired =>
      'जारी रखने के लिए ईमेल सत्यापन ज़रूरी है।';

  @override
  String get authAcceptTermsError => 'कृपया नियम और शर्तें पढ़कर स्वीकार करें।';

  @override
  String get authPasswordsDoNotMatch => 'पासवर्ड मेल नहीं खाते।';

  @override
  String get authValidDateOfBirthError => 'कृपया जन्मतिथि सही दर्ज करें।';

  @override
  String authSignInFailure(String error) {
    return 'साइन इन विफल: $error';
  }

  @override
  String authPasskeySignInFailure(String error) {
    return 'पासकी से साइन इन विफल: $error';
  }

  @override
  String authAccountCreationFailure(String error) {
    return 'खाता नहीं बन सका: $error';
  }

  @override
  String get householdCreateGroupDialogTitle => 'परिवार / समूह बनाएँ';

  @override
  String get householdCreate => 'बनाएँ';

  @override
  String get householdGroupNameLabel => 'समूह का नाम';

  @override
  String get householdGroupNameHint => 'जैसे: घर का बजट, गोवा यात्रा';

  @override
  String get householdMembersLabel => 'सदस्य (अल्पविराम से अलग करें)';

  @override
  String get householdMonthlyBudgetLabel => 'मासिक बजट (₹, वैकल्पिक)';

  @override
  String householdAddExpenseTitle(String name) {
    return 'खर्च जोड़ें • $name';
  }

  @override
  String get householdExpenseDescriptionLabel => 'विवरण';

  @override
  String get householdExpenseDescriptionHint => 'जैसे: किराना, बिजली';

  @override
  String get householdPaidByLabel => 'भुगतानकर्ता';

  @override
  String get householdSplitEquallyLabel => 'इनमें बराबर बाँटें:';

  @override
  String get householdNewGroup => 'नया समूह';

  @override
  String get householdSyncNotice =>
      'समूह के खर्च असीमित और मुफ़्त • साइन इन होने पर सुरक्षित रूप से सिंक होते हैं।';

  @override
  String get householdEmptyTitle => 'अभी कोई समूह नहीं';

  @override
  String get householdEmptyMessage =>
      'बिल बाँटने और हिसाब आसानी से चुकाने के लिए साझा पारिवारिक बजट या यात्रा समूह बनाएँ।';

  @override
  String householdGroupExpenseCount(int count) {
    return '$count खर्च';
  }

  @override
  String householdSpentOf(String spent, String budget) {
    return '$budget में से $spent खर्च';
  }

  @override
  String get householdSettleUpBalances => 'हिसाब चुकाने की शेष राशि';

  @override
  String householdSettlementOwes(String from, String to) {
    return '$from को $to को देना है';
  }

  @override
  String get smartRuleAddDialogTitle => 'कस्टम नियम जोड़ें';

  @override
  String get smartRuleMatchPatternLabel =>
      'मिलान पैटर्न (जैसे SWIGGY* या ^UBER)';

  @override
  String get smartRuleMatchTypeLabel => 'मिलान का प्रकार';

  @override
  String get smartRuleContains => 'शामिल है';

  @override
  String get smartRuleStartsWith => 'इससे शुरू होता है (उपसर्ग)';

  @override
  String get smartRuleRegularExpression => 'रेगुलर एक्सप्रेशन (Regex)';

  @override
  String get smartRuleTargetCategoryLabel => 'लक्ष्य श्रेणी';

  @override
  String get smartRuleTagsLabel => 'टैग (अल्पविराम से अलग करें, वैकल्पिक)';

  @override
  String get smartRuleSave => 'नियम सहेजें';

  @override
  String get smartRuleNoChanges =>
      'सभी लेन-देन पहले से व्यवस्थित और श्रेणीबद्ध हैं!';

  @override
  String smartRulePreviewUpdates(int count) {
    return '$count स्मार्ट बदलावों का पूर्वावलोकन';
  }

  @override
  String get smartRuleApplyAll => 'सभी लागू करें';

  @override
  String smartRuleUpdatedTransactions(int count) {
    return '$count लेन-देन अपडेट किए गए।';
  }

  @override
  String get smartRuleUndo => 'वापस लें';

  @override
  String get smartRuleRevertedChanges => 'बैच बदलाव वापस ले लिए गए।';

  @override
  String get smartRuleAddButton => 'नियम जोड़ें';

  @override
  String get smartRuleLivePayeeTitle => 'लाइव भुगतानकर्ता सफ़ाई और AI परीक्षक';

  @override
  String get smartRuleTestRawTextLabel => 'कच्चा UPI / बैंक टेक्स्ट जाँचें';

  @override
  String smartRuleCleanedPayee(String payee) {
    return 'साफ़ किया गया भुगतानकर्ता: $payee';
  }

  @override
  String smartRuleSuggestedCategory(String category) {
    return 'सुझाई गई श्रेणी: $category';
  }

  @override
  String smartRuleTagsSummary(String tags) {
    return 'टैग: $tags';
  }

  @override
  String smartRuleReasonSummary(String reason) {
    return 'कारण: $reason';
  }

  @override
  String get smartRuleAnalyzePastTransactions =>
      'पिछले लेन-देन का विश्लेषण और पुनः श्रेणीकरण करें';

  @override
  String smartRuleCustomRulesCount(int count) {
    return 'कस्टम नियम ($count)';
  }

  @override
  String get smartRuleEmptyHint =>
      'अभी कोई कस्टम नियम नहीं। उदाहरण: पैटर्न \"SWIGGY*\" → श्रेणी \"Food\"।';

  @override
  String smartRuleMatchTypeSummary(String type) {
    return 'मिलान प्रकार: $type';
  }

  @override
  String get suggestionsScreenTitle => 'सुझाव';

  @override
  String get suggestionsReadTermsAndRiskDisclosure =>
      'नियम और जोखिम प्रकटीकरण पढ़ें';

  @override
  String get suggestionsIntro =>
      'इस खाते में सहेजे गए रिकॉर्ड पर आधारित विचार।';

  @override
  String get suggestionsSaveMore => 'ज़्यादा बचाएँ';

  @override
  String get suggestionsGrowMoney => 'धन बढ़ाएँ';

  @override
  String get suggestionsForYou => 'आपके लिए (आपके डेटा पर आधारित)';

  @override
  String get suggestionsEducationOnly =>
      'आपके दर्ज डेटा पर आधारित शैक्षिक जानकारी — यह लाइसेंस प्राप्त वित्तीय सलाह नहीं है।';

  @override
  String get suggestionsMonthSoFar => 'इस महीने का अब तक का हाल';

  @override
  String suggestionsMonthSummary(String income, String spending) {
    return 'दर्ज आय $income · दर्ज खर्च $spending।';
  }

  @override
  String get suggestionsAddIncomeForRate =>
      'व्यक्तिगत बचत दर निकालने के लिए आय दर्ज करें।';

  @override
  String suggestionsRecordedSavingsRate(String rate) {
    return 'दर्ज बचत दर: $rate% (आय में से दर्ज खर्च घटाकर)।';
  }

  @override
  String get suggestionsSavingsRateUncapped =>
      'पैमाना 0% से 100% तक दिखाया गया है; दर्ज दर सीमित नहीं है।';

  @override
  String get suggestionsSavingsRateLabel => 'दर्ज बचत दर';

  @override
  String get suggestionsNoCategoryTitle =>
      'श्रेणी संबंधी जानकारी यहाँ दिखाई देगी';

  @override
  String get suggestionsNoCategoryBody =>
      'श्रेणी-विशिष्ट सुझाव पाने के लिए इस महीने आपातकालीन खर्चों के अलावा कुछ खर्च दर्ज करें।';

  @override
  String suggestionsReviewCategoryTitle(String category) {
    return '$category की समीक्षा करें';
  }

  @override
  String suggestionsCategoryCut(String spent, int percent, String cut) {
    return 'इस महीने $spent दर्ज हुए। यदि आपको ठीक लगे, तो $percent% की कमी लगभग $cut होगी—यह केवल अनुमान है, बचत का वादा नहीं।';
  }

  @override
  String get suggestionsWhatIf => 'अगर ऐसा हो:';

  @override
  String get suggestionsMarkDone => 'पूरा चिह्नित करें';

  @override
  String get suggestionsDismiss => 'खारिज करें';

  @override
  String get suggestionsReviewCategoryAction => 'श्रेणी की समीक्षा करें';

  @override
  String get suggestionsSetSafeLimitTitle => 'खर्च की सुरक्षित सीमा तय करें';

  @override
  String get suggestionsBudgetBufferTitle => 'बजट में शेष राशि';

  @override
  String get suggestionsCreateBudgetBody =>
      'इस महीने के खर्च की अपनी चुनी सीमा से तुलना करने के लिए बजट बनाएँ।';

  @override
  String suggestionsBudgetRemainingBody(
    String name,
    String remaining,
    String amount,
  ) {
    return '$name में से $amount में $remaining शेष है। गैर-ज़रूरी खर्च से पहले योजना देखें।';
  }

  @override
  String get suggestionsOpenBudget => 'बजट प्लानर खोलें';

  @override
  String get suggestionsMindfulHabitTitle => 'सोच-समझकर खर्च करने की आदत बनाएँ';

  @override
  String get suggestionsNoRegularExpenses =>
      'इस महीने का कोई नियमित खर्च अभी दर्ज नहीं है। खरीदारी के समय उसे दर्ज करें और कम खर्च वाले दिन का लक्ष्य चुनें।';

  @override
  String suggestionsSpendingDays(int days) {
    return 'इस महीने $days दिन नियमित खर्च दर्ज हुए। कम खर्च वाला एक दिन तय करने की कोशिश करें और खरीदारी के समय दर्ज करें।';
  }

  @override
  String get suggestionsSpendingDaysFootnote =>
      'यह केवल दर्ज खर्च वाले दिनों की गिनती है; बिना प्रविष्टि वाला दिन इस बात का प्रमाण नहीं कि खर्च नहीं हुआ।';

  @override
  String get suggestionsReviewTransactions => 'लेन-देन की समीक्षा करें';

  @override
  String get suggestionsUpcomingDebitsTitle => 'आगामी आवर्ती डेबिट';

  @override
  String get suggestionsNoUpcomingDebits =>
      'अगले 30 दिनों के लिए कोई सक्रिय ऑटोपे डेबिट दर्ज नहीं है। सुनिश्चित करें कि आपके आवर्ती बिल अपडेट हैं।';

  @override
  String suggestionsUpcomingDebitCount(int count, String total) {
    return 'सहेजे गए आदेशों के अनुसार, अगले 30 दिनों में $count सक्रिय डेबिट देय हैं, कुल $total।';
  }

  @override
  String get suggestionsReviewAutopay => 'ऑटोपे की समीक्षा करें';

  @override
  String get suggestionsEmergencyBufferTitle => 'आपातकालीन बफ़र संदर्भ';

  @override
  String suggestionsEmergencyBufferBody(String reference) {
    return 'इस महीने का दर्ज खर्च तीन गुना $reference है। इसे योजना के संदर्भ के रूप में लें—व्यक्तिगत लक्ष्य नहीं—और अपनी ज़रूरत के अनुसार बदलें।';
  }

  @override
  String suggestionsCurrentLedgerBalance(String balance) {
    return 'खाता-बही में वर्तमान शेष: $balance। इसकी ज़रूरत पहले से बिलों या देनदारियों के लिए हो सकती है।';
  }

  @override
  String get suggestionsAddBalances =>
      'खाता-बही का वर्तमान शेष देखने के लिए खाते की शेष राशि जोड़ें या जाँचें।';

  @override
  String get suggestionsPlanBufferAction =>
      'बजट प्लानर में बफ़र की योजना बनाएँ';

  @override
  String get suggestionsSurplusReferenceTitle =>
      'अतिरिक्त राशि का संदर्भ, निवेश योग्य राशि नहीं';

  @override
  String suggestionsSurplusReferenceBody(String balance, String surplus) {
    return 'खाता-बही में वर्तमान शेष: $balance। मासिक अतिरिक्त राशि का सरल संदर्भ $surplus है (सकारात्मक मासिक बचत और खाते के शेष में से कम राशि)। पहले निकट भविष्य के बिल और आपातकालीन बफ़र अलग रखें।';
  }

  @override
  String get suggestionsSurplusFootnote =>
      'इस गणना में आपके लक्ष्य, कर्ज़, आश्रित, कर स्थिति या जोखिम क्षमता शामिल नहीं हैं।';

  @override
  String get suggestionsPortfolioTitle => 'MyMoney में दर्ज पोर्टफोलियो';

  @override
  String get suggestionsNoActiveHoldings =>
      'अभी कोई सक्रिय होल्डिंग दर्ज नहीं है।';

  @override
  String suggestionsHoldingsRecorded(int count, String cost) {
    return '$count होल्डिंग की दर्ज खरीद लागत $cost है। यह लागत-आधारित डेटा है, लाइव मूल्यांकन नहीं।';
  }

  @override
  String get suggestionsPortfolioFootnote =>
      'इन सुझावों में लाइव बाज़ार मूल्यांकन या रिटर्न का अनुमान इस्तेमाल नहीं होता।';

  @override
  String get suggestionsLearnAssetCategories =>
      'विभिन्न संपत्ति श्रेणियों के बारे में जानें';

  @override
  String get suggestionsHowItWorks => 'यह कैसे काम करता है';

  @override
  String get suggestionsTypicalRiskReturn => 'आम जोखिम और रिटर्न प्रोफ़ाइल';

  @override
  String get suggestionsLiquidityLockIn => 'तरलता और लॉक-इन';

  @override
  String get suggestionsTaxCostIndia => 'कर और लागत की जानकारी (भारत)';

  @override
  String get suggestionsBestSuitedHorizon => 'उपयुक्त समयावधि';

  @override
  String get suggestionsInvestmentChecklist => 'निवेश से पहले ज़रूरी जाँचसूची';

  @override
  String get suggestionsProductDisclaimer =>
      'केवल शैक्षिक जानकारी। उत्पाद की शर्तें, कर और जोखिम अलग-अलग होते हैं; रिटर्न की कोई गारंटी नहीं है।';

  @override
  String get suggestionsRefreshingHistory =>
      'बाज़ार का इतिहास रीफ़्रेश हो रहा है';

  @override
  String get suggestionsStoredHistory => 'सहेजा गया बाज़ार इतिहास';

  @override
  String get suggestionsCheckingSavedPrices =>
      'उपलब्ध ऐतिहासिक स्रोत और सहेजे गए सोने-चाँदी के रिकॉर्ड जाँचे जा रहे हैं…';

  @override
  String get suggestionsReadingSavedPrices =>
      'सहेजा गया सोने-चाँदी का मूल्य इतिहास पढ़ा जा रहा है…';

  @override
  String get suggestionsHistoryReadErrorTitle =>
      'बाज़ार इतिहास पढ़ा नहीं जा सका';

  @override
  String get suggestionsHistoryReadErrorBody =>
      'सहेजा गया इतिहास लोड नहीं हो सका। रीफ़्रेश करें; सहेजे गए मूल्यों में बदलाव नहीं हुआ।';

  @override
  String get suggestionsRefreshHistoricalPrices =>
      'ऐतिहासिक कीमतें रीफ़्रेश करें';

  @override
  String get suggestionsNoSavedHistoryTitle =>
      'सोने/चाँदी का इतिहास अभी सहेजा नहीं गया';

  @override
  String get suggestionsNoSavedHistoryBody =>
      'दैनिक श्रृंखला उपलब्ध होने तक ऐतिहासिक मानदंड नहीं दिखेगा। समर्थित स्रोत और सहेजे गए रिकॉर्ड जाँचने के लिए रीफ़्रेश करें।';

  @override
  String get suggestionsRefreshing => 'रीफ़्रेश हो रहा है…';

  @override
  String get suggestionsStoredPriceChanges =>
      'सहेजे गए ऐतिहासिक मूल्य परिवर्तन';

  @override
  String suggestionsHistoricalTrend(
    String asset,
    String change,
    String start,
    String end,
  ) {
    return '$asset: $start से $end तक $change%';
  }

  @override
  String suggestionsSource(String source) {
    return 'स्रोत: $source';
  }

  @override
  String get suggestionsStoredOnlyDisclaimer =>
      'यह केवल सहेजे गए ऐतिहासिक अवलोकनों से निकाला गया है। पुराने मूल्य परिवर्तन पूर्वानुमान, अपेक्षित रिटर्न या सिफ़ारिश नहीं हैं।';

  @override
  String get suggestionsHistoricalPricesUnavailable =>
      'अभी ऐतिहासिक कीमतें उपलब्ध नहीं हैं। कनेक्शन जाँचें; सहेजे गए रिकॉर्ड वैसे ही रहेंगे।';

  @override
  String suggestionsHistoricalPricesChecked(int count) {
    return 'ऐतिहासिक कीमतें जाँची गईं। $count सहेजी गई श्रृंखलाएँ दिख रही हैं।';
  }

  @override
  String get suggestionsRefreshError =>
      'ऐतिहासिक कीमतें रीफ़्रेश नहीं हो सकीं। कृपया फिर प्रयास करें।';

  @override
  String get suggestionsSavingsRatePending =>
      'आय दर्ज होने के बाद बचत दर दिखाई देगी।';

  @override
  String get suggestionsBudgetProgressUnavailable =>
      'इस बजट राशि के लिए प्रगति की तुलना उपलब्ध नहीं है।';

  @override
  String suggestionsBudgetProgress(String spent, String amount) {
    return 'बजट $amount में से $spent दर्ज खर्च';
  }

  @override
  String get suggestionsLedgerBufferDisclaimer =>
      'खाता-बही के शेष की तुलना केवल संदर्भ से की गई है; बिल और देनदारियाँ घटाई नहीं गई हैं।';

  @override
  String get suggestionsRiskDisclaimer =>
      'निवेश बाज़ार जोखिमों के अधीन हैं। MyMoney के सभी सुझाव केवल जानकारी और शिक्षा के लिए हैं—ये वित्तीय सलाह नहीं हैं और न ही किसी रिटर्न की गारंटी देते हैं। निवेश से पहले स्वयं शोध करें या SEBI-पंजीकृत / योग्य वित्तीय सलाहकार से परामर्श लें।';

  @override
  String personalizedMonthlySurplus(String surplus, String rate) {
    return 'आपकी दर्ज मासिक बचत ₹$surplus है (दर्ज आय का $rate%)। पहले इसका उचित हिस्सा आपातकालीन निधि में रखने पर विचार करें; निकट भविष्य के बिल और बफ़र की ज़रूरतें पूरी होने के बाद ही छोटा, वहनीय SIP या RD चुनें।';
  }

  @override
  String get personalizedIncomeAtLimit =>
      'आपका दर्ज खर्च अभी मासिक आय के बराबर या उससे अधिक है। नियमित निवेश शुरू करने से पहले सबसे बड़े लचीले खर्च की समीक्षा करें।';

  @override
  String get personalizedAddIncome =>
      'दर्ज डेटा से मासिक बचत दर और अतिरिक्त राशि का अनुमान लगाने के लिए आय दर्ज करें।';

  @override
  String personalizedTopCategory(String category, String share, String cap) {
    return '$category आपकी सबसे बड़ी दर्ज श्रेणी है—वर्गीकृत खर्च का $share%। लगभग ₹$cap की मासिक सीमा (वर्तमान दर्ज राशि से करीब 10% कम) समीक्षा का एक उपयोगी बिंदु हो सकती है।';
  }

  @override
  String personalizedEmergencyBuffer(String months, String low, String high) {
    return 'खाता-बही का शेष इस महीने के दर्ज खर्च के लगभग $months महीने के बराबर है; 3–6 महीने की आपातकालीन निधि का संदर्भ ₹$low–₹$high है। किसी शेष राशि को उपलब्ध मानने से पहले बिल और देनदारियाँ जाँचें।';
  }

  @override
  String get personalizedNoExpenseHistory =>
      'एक महीने के खर्च दर्ज होने पर MyMoney खाता-बही के शेष की तुलना 3–6 महीने की आपातकालीन निधि के संदर्भ से कर सकता है।';

  @override
  String get personalizedNoInvestedCapital =>
      'अभी निवेश की गई पूँजी दर्ज नहीं है। शुरुआती जाँचसूची: खाते और उत्पाद शुल्क समझें, तय करें कि पैसे की ज़रूरत कब होगी, जोखिम और तरलता देखें, और बजट अनुमति दे तभी शुरुआत करें।';

  @override
  String personalizedConcentratedPortfolio(String asset) {
    return 'दर्ज खरीद लागत $asset में केंद्रित है। जानें कि अलग-अलग संपत्ति प्रकारों में विविधीकरण जोखिम को कैसे बदल सकता है; MyMoney लक्ष्य आवंटन का अनुमान या रिटर्न की भविष्यवाणी नहीं करता।';
  }

  @override
  String personalizedPortfolioMix(int count) {
    return 'आपकी दर्ज खरीद लागत $count संपत्ति प्रकारों में है। देखें कि यह मिश्रण आपकी समयावधि, तरलता की ज़रूरत और नुकसान सहने की क्षमता से मेल खाता है या नहीं।';
  }

  @override
  String personalizedAgeContext(int age) {
    return 'आपकी प्रोफ़ाइल में उम्र $age वर्ष दर्ज है। परिस्थितियाँ बदलने पर समयावधि, निकट भविष्य की ज़रूरतें और जोखिम सहने की क्षमता फिर देखें; केवल उम्र से उपयुक्त निवेश तय नहीं होता।';
  }

  @override
  String get deselectAllLabel => 'सभी अचयनित करें';

  @override
  String get trashRestoreAllLabel => 'सभी पुनर्स्थापित करें';

  @override
  String get trashTransactionsTab => 'लेन-देन';

  @override
  String get trashAccountsTab => 'खाते';

  @override
  String get trashInvestmentsTab => 'निवेश';

  @override
  String get trashTransactionRestored =>
      'लेन-देन पुनर्स्थापित हुआ। इसे देखने के लिए लेन-देन पर जाएँ।';

  @override
  String trashRestoreTransactionFailed(String error) {
    return 'लेन-देन पुनर्स्थापित नहीं हो सका: $error';
  }

  @override
  String get trashDeleteTransactionConfirmTitle =>
      'लेन-देन स्थायी रूप से हटाएँ?';

  @override
  String trashDeleteTransactionConfirmMessage(String title) {
    return '\"$title\" स्थायी रूप से हटाया जाएगा। इसे वापस नहीं किया जा सकता।';
  }

  @override
  String get trashTransactionDeleted => 'लेन-देन स्थायी रूप से हटाया गया।';

  @override
  String trashDeleteTransactionFailed(String error) {
    return 'लेन-देन हटाया नहीं जा सका: $error';
  }

  @override
  String trashRestoreTransactionsConfirmTitle(int count) {
    return '$count लेन-देन पुनर्स्थापित करें?';
  }

  @override
  String get trashRestoreTransactionsConfirmMessage =>
      'सभी चुने गए लेन-देन आपके इतिहास और खाते की शेष राशि में वापस जोड़े जाएँगे।';

  @override
  String trashTransactionsRestored(int count) {
    return '$count लेन-देन पुनर्स्थापित हुए।';
  }

  @override
  String trashRestoreSelectedFailed(String error) {
    return 'चुने गए लेन-देन पुनर्स्थापित नहीं हो सके: $error';
  }

  @override
  String trashDeleteTransactionsConfirmTitle(int count) {
    return '$count लेन-देन स्थायी रूप से हटाएँ?';
  }

  @override
  String get trashDeleteTransactionsConfirmMessage =>
      'यह कार्रवाई वापस नहीं की जा सकती। चुने गए लेन-देन हमेशा के लिए मिटा दिए जाएँगे।';

  @override
  String trashTransactionsDeleted(int count) {
    return '$count लेन-देन स्थायी रूप से हटाए गए।';
  }

  @override
  String trashDeleteSelectedFailed(String error) {
    return 'चुने गए लेन-देन स्थायी रूप से हटाए नहीं जा सके: $error';
  }

  @override
  String get trashAccountRestored => 'खाता पुनर्स्थापित हुआ।';

  @override
  String trashRestoreAccountFailed(String error) {
    return 'खाता पुनर्स्थापित नहीं हो सका: $error';
  }

  @override
  String get trashDeleteAccountConfirmTitle => 'खाता स्थायी रूप से हटाएँ?';

  @override
  String trashDeleteAccountConfirmMessage(String name) {
    return '\"$name\" केवल तभी हटाया जा सकता है जब उसका कोई लेन-देन या ट्रांसफ़र इतिहास न हो।';
  }

  @override
  String get trashAccountDeleted => 'खाता स्थायी रूप से हटाया गया।';

  @override
  String trashAccountProtected(String error) {
    return 'खाता सुरक्षित है: $error';
  }

  @override
  String get trashInvestmentRestored => 'निवेश रिकॉर्ड पुनर्स्थापित हुआ।';

  @override
  String trashRestoreInvestmentFailed(String error) {
    return 'निवेश रिकॉर्ड पुनर्स्थापित नहीं हो सका: $error';
  }

  @override
  String get trashDeleteInvestmentConfirmTitle =>
      'निवेश रिकॉर्ड स्थायी रूप से हटाएँ?';

  @override
  String trashDeleteInvestmentConfirmMessage(String type, String asset) {
    return '$type • $asset स्थायी रूप से हटाया जाएगा। इसे वापस नहीं किया जा सकता।';
  }

  @override
  String get trashInvestmentDeleted => 'निवेश रिकॉर्ड स्थायी रूप से हटाया गया।';

  @override
  String trashDeleteInvestmentFailed(String error) {
    return 'निवेश रिकॉर्ड स्थायी रूप से हटाया नहीं जा सका: $error';
  }

  @override
  String trashRestoreInvestmentsConfirmTitle(int count) {
    return '$count निवेश पुनर्स्थापित करें?';
  }

  @override
  String get trashRestoreInvestmentsConfirmMessage =>
      'चुने गए निवेश रिकॉर्ड पुनर्स्थापित किए जाएँगे।';

  @override
  String trashInvestmentsRestored(int count) {
    return '$count निवेश रिकॉर्ड पुनर्स्थापित हुए।';
  }

  @override
  String trashInvestmentsRestorePartial(
    int restored,
    int failed,
    String error,
  ) {
    return '$restored पुनर्स्थापित; $failed पुनर्स्थापित नहीं हो सके। $error';
  }

  @override
  String trashDeleteInvestmentsConfirmTitle(int count) {
    return '$count निवेश स्थायी रूप से हटाएँ?';
  }

  @override
  String get trashDeleteInvestmentsConfirmMessage =>
      'यह कार्रवाई वापस नहीं की जा सकती।';

  @override
  String trashInvestmentsDeleted(int count) {
    return '$count निवेश रिकॉर्ड स्थायी रूप से हटाए गए।';
  }

  @override
  String trashInvestmentsDeletePartial(int deleted, int failed, String error) {
    return '$deleted हटाए गए; $failed हटाए नहीं जा सके। $error';
  }

  @override
  String get trashExpiresSoon => 'जल्द समाप्त होगा';

  @override
  String trashTimeRemainingDaysHours(int days, int hours) {
    return '$days दिन $hours घंटे शेष';
  }

  @override
  String trashTimeRemainingHoursMinutes(int hours, int minutes) {
    return '$hours घंटे $minutes मिनट शेष';
  }

  @override
  String get trashNoInvestments => 'हटाए गए निवेश रिकॉर्ड नहीं हैं';

  @override
  String trashSelectedCount(int count) {
    return '$count चुने गए';
  }

  @override
  String trashDeletedAt(String date) {
    return 'हटाया गया: $date';
  }

  @override
  String get trashCalculatingExpiry => 'समाप्ति समय की गणना हो रही है…';

  @override
  String trashRetentionUpdated(int days) {
    return 'ट्रैश में रखने की अवधि $days दिन की गई।';
  }

  @override
  String trashRetentionUpdateFailed(String error) {
    return 'रखने की अवधि अपडेट नहीं हो सकी: $error';
  }

  @override
  String trashDaysLabel(int days) {
    return '$days दिन';
  }

  @override
  String get trashNoTransactions => 'हटाए गए लेन-देन नहीं हैं';

  @override
  String get trashNoAccounts => 'हटाए गए खाते नहीं हैं';

  @override
  String get trashRefreshTooltip => 'रीफ़्रेश करें';

  @override
  String get trashDeletedItemsHint =>
      'चुनी गई अवधि के बाद हटाए गए आइटम स्थायी रूप से मिटा दिए जाएँगे।';

  @override
  String budgetDeleteFailed(String error) {
    return 'बजट हटाया नहीं जा सका: $error';
  }

  @override
  String budgetLoadFailed(String error) {
    return 'बजट लोड नहीं हो सके: $error';
  }

  @override
  String get budgetDescription =>
      'कुल और श्रेणी की खर्च सीमाएँ ट्रैक करें। आपातकालीन भुगतान शामिल नहीं हैं।';

  @override
  String get budgetEmptyHint =>
      'खर्च की पहली सीमा तय करने के लिए बजट जोड़ें पर टैप करें।';

  @override
  String budgetDeletedUndoMessage(String name) {
    return '\"$name\" हटाया गया';
  }

  @override
  String get budgetRefreshTooltip => 'रीफ़्रेश करें';

  @override
  String budgetLookbackDescription(int months) {
    return 'पिछले $months महीनों का केवल बजट-योग्य खर्च';
  }

  @override
  String get budgetSixMonthsLabel => '6 महीने';

  @override
  String get budgetOneYearLabel => '1 वर्ष';

  @override
  String get budgetTotalEligibleSpending => 'कुल योग्य खर्च';

  @override
  String get budgetMonthlySpendingTrend => 'मासिक खर्च का रुझान';

  @override
  String get budgetChartZoomHint =>
      'महीनों में ज़ूम करने के लिए पिंच करें, व्हील चलाएँ या + / − उपयोग करें';

  @override
  String get budgetSpentLabel => 'खर्च';

  @override
  String get budgetCategoryWiseSpending => 'श्रेणी के अनुसार खर्च';

  @override
  String budgetTopCategories(int count) {
    return 'इस अवधि की शीर्ष $count श्रेणियाँ';
  }

  @override
  String get budgetNoEligibleSpending =>
      'इस अवधि में कोई योग्य खर्च दर्ज नहीं है।';

  @override
  String get budgetAnalyticsExclusionNote =>
      'आपातकालीन लेन-देन, आय और हटाए गए लेन-देन शामिल नहीं हैं। इससे आपके मौजूदा बजट अलर्ट नहीं बदलते।';

  @override
  String get budgetExceededWarning => 'बजट सीमा पार हो गई';

  @override
  String get budgetUsedWarning => 'आपने इस बजट का 80% से अधिक उपयोग किया है';

  @override
  String get budgetEditLabel => 'बदलें';

  @override
  String get budgetDeleteLabel => 'हटाएँ';

  @override
  String budgetSpentAmount(String amount) {
    return 'खर्च  $amount';
  }

  @override
  String budgetLimitAmount(String amount) {
    return 'सीमा  $amount';
  }

  @override
  String budgetRemainingAmount(String amount) {
    return '$amount शेष';
  }

  @override
  String budgetOverLimitAmount(String amount) {
    return 'सीमा से $amount अधिक';
  }

  @override
  String get budgetCreateTitle => 'बजट बनाएँ';

  @override
  String get budgetEditTitle => 'बजट बदलें';

  @override
  String get budgetNameOptional => 'बजट का नाम (वैकल्पिक)';

  @override
  String get budgetNameExample => 'जैसे: मासिक खर्च';

  @override
  String get budgetAmountLabel => 'बजट राशि';

  @override
  String get budgetAmountValidation => 'शून्य से अधिक राशि दर्ज करें';

  @override
  String get budgetTypeLabel => 'बजट का प्रकार';

  @override
  String get budgetOverallType => 'कुल बजट';

  @override
  String budgetCategoryOption(String category) {
    return '$category श्रेणी';
  }

  @override
  String budgetCategoryDefaultName(String category) {
    return '$category बजट';
  }

  @override
  String get budgetPeriodLabel => 'बजट अवधि';

  @override
  String budgetStartDate(String date) {
    return 'शुरू: $date';
  }

  @override
  String budgetEndDate(String date) {
    return 'समाप्त: $date';
  }

  @override
  String get budgetEmergencyExcludedNote =>
      'बजट की गणना से आपातकालीन लेन-देन अपने आप बाहर रखे जाते हैं।';

  @override
  String get budgetSaveLabel => 'बजट सहेजें';

  @override
  String budgetSaveFailed(String error) {
    return 'बजट सहेजा नहीं जा सका: $error';
  }

  @override
  String get budgetPeriodWeekly => 'साप्ताहिक';

  @override
  String get budgetPeriodMonthly => 'मासिक';

  @override
  String get budgetPeriodYearly => 'वार्षिक';

  @override
  String get budgetPeriodCustom => 'कस्टम';

  @override
  String get budgetCategoryFood => 'भोजन';

  @override
  String get budgetCategoryTravel => 'यात्रा';

  @override
  String get budgetCategoryPersonal => 'व्यक्तिगत';

  @override
  String get budgetCategoryWork => 'काम';

  @override
  String get budgetCategoryBills => 'बिल';

  @override
  String get budgetCategoryShopping => 'खरीदारी';

  @override
  String get budgetCategoryHealth => 'स्वास्थ्य';

  @override
  String get budgetCategoryEducation => 'शिक्षा';

  @override
  String get budgetCategoryOther => 'अन्य';

  @override
  String get transactionViewRefunds => 'देखें';

  @override
  String transactionTrackedDuplicateRefund(String amount) {
    return '$amount के डुप्लिकेट रिफंड को ट्रैक किया जा रहा है (अनुमानित समय 7 दिन)।';
  }

  @override
  String transactionMarkedRefunded(String source, String amount) {
    return '$source का रिफंड ($amount) प्राप्त के रूप में चिह्नित किया।';
  }

  @override
  String transactionPendingDuplicateRefundArrived(String amount) {
    return 'लगता है कि $amount का लंबित डुप्लिकेट रिफंड आ गया है। प्राप्त के रूप में चिह्नित करें?';
  }

  @override
  String get transactionMarkRefunded => 'रिफंड प्राप्त चिह्नित करें';

  @override
  String get transactionDismiss => 'खारिज करें';

  @override
  String transactionPossibleDuplicateTwice(String amount) {
    return 'संभावित डुप्लिकेट शुल्क: $amount दो बार कटा। अतिरिक्त शुल्क को लंबित रिफंड के रूप में ट्रैक करें?';
  }

  @override
  String transactionPossibleDuplicateMultiple(String amount) {
    return 'संभावित डुप्लिकेट शुल्क: $amount कई बार कटा। अतिरिक्त शुल्क को लंबित रिफंड के रूप में ट्रैक करें?';
  }

  @override
  String transactionDuplicateMerchantReason(String merchant, String reason) {
    return '$merchant · $reason';
  }

  @override
  String get transactionChargedTwiceTrackRefund =>
      'दो बार शुल्क (रिफंड ट्रैक करें)';

  @override
  String get transactionTrackRefund => 'रिफंड ट्रैक करें';

  @override
  String get transactionSamePaymentMerge => 'एक ही भुगतान (मिलाएँ)';

  @override
  String get transactionAllAccountsCards => 'सभी खाते और कार्ड';

  @override
  String get transactionAnyAmount => 'कोई भी';

  @override
  String get transactionMinAmount => 'न्यूनतम राशि';

  @override
  String get transactionMaxAmount => 'अधिकतम राशि';

  @override
  String get transactionAllCategories => 'सभी श्रेणियाँ';

  @override
  String get transactionFromDate => 'इस तारीख से';

  @override
  String get transactionToDate => 'इस तारीख तक';

  @override
  String get transactionMinExceedsMax =>
      'न्यूनतम राशि अधिकतम राशि से ज़्यादा नहीं हो सकती।';

  @override
  String transactionSelectedCount(int count) {
    return '$count चुने गए';
  }

  @override
  String get transactionMoveSelectedToTrash => 'चुने गए ट्रैश में भेजें';

  @override
  String get transactionImportStatementTooltip =>
      'बैंक स्टेटमेंट आयात करें (PDF, Excel, CSV)';

  @override
  String get transactionFilterTooltip => 'लेन-देन फ़िल्टर करें';

  @override
  String transactionFilterActiveTooltip(int count) {
    return 'लेन-देन फ़िल्टर करें ($count सक्रिय)';
  }

  @override
  String get transactionClearSearchTooltip => 'लेन-देन खोज साफ़ करें';

  @override
  String transactionEntriesCount(int count) {
    return '$count प्रविष्टियाँ';
  }

  @override
  String get transactionClearFilters => 'फ़िल्टर साफ़ करें';

  @override
  String transactionAmountPrefix(String amount) {
    return 'राशि: $amount';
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
    return '₹$amount से कम';
  }

  @override
  String transactionAboveAmount(String amount) {
    return '₹$amount से अधिक';
  }

  @override
  String get transactionAmount500To2000 => '₹500 – ₹2,000';

  @override
  String get transactionFilterEmergency => 'आपातकालीन';

  @override
  String get transactionFilterInvestment => 'निवेश';

  @override
  String get transactionMonthJan => 'जन॰';

  @override
  String get transactionMonthFeb => 'फ़र॰';

  @override
  String get transactionMonthMar => 'मार्च';

  @override
  String get transactionMonthApr => 'अप्रैल';

  @override
  String get transactionMonthMay => 'मई';

  @override
  String get transactionMonthJun => 'जून';

  @override
  String get transactionMonthJul => 'जुल॰';

  @override
  String get transactionMonthAug => 'अग॰';

  @override
  String get transactionMonthSep => 'सित॰';

  @override
  String get transactionMonthOct => 'अक्टू॰';

  @override
  String get transactionMonthNov => 'नव॰';

  @override
  String get transactionMonthDec => 'दिस॰';

  @override
  String get trashInvestmentTypeBuy => 'खरीद';

  @override
  String get trashInvestmentTypeSell => 'बिक्री';

  @override
  String get themePresetSaveDialogTitle => 'कस्टम प्रीसेट सहेजें';

  @override
  String get themePresetNameLabel => 'प्रीसेट का नाम';

  @override
  String get themePresetNameHint => 'जैसे, मेरा एमराल्ड';

  @override
  String get themeAppearanceStudioTitle => 'रूप-रंग और टैब रंग स्टूडियो';

  @override
  String get themeDisplayModeLabel => 'डिस्प्ले मोड';

  @override
  String get themeModeSystem => 'सिस्टम';

  @override
  String get themeModeLight => 'हल्का';

  @override
  String get themeModeDark => 'गहरा';

  @override
  String get themeAdvancedTitle => 'उन्नत';

  @override
  String get themeAdvancedDescription =>
      'लेआउट, नेविगेशन, हर टैब के रंग और कस्टम नियंत्रण';

  @override
  String get themeDashboardLayoutPresetLabel => 'डैशबोर्ड लेआउट प्रीसेट';

  @override
  String get themeSidebarNavigationStyleLabel => 'साइडबार नेविगेशन शैली';

  @override
  String get themeCustomizeTabScopeLabel => 'हर टैब या सभी टैब अनुकूलित करें';

  @override
  String get themeAllTabsGlobalLabel => 'सभी टैब (वैश्विक)';

  @override
  String get themeGlobalPreviewLabel => 'वैश्विक पूर्वावलोकन';

  @override
  String themeTabPreviewLabel(String tab) {
    return '$tab टैब का पूर्वावलोकन';
  }

  @override
  String get themePreviewContrastDescription =>
      'सतह, कार्ड और चार्ट का लाइव कंट्रास्ट';

  @override
  String get themeColorPalettesLabel => 'रंग पैलेट';

  @override
  String get themeSaveCurrentPalettePreset =>
      'मौजूदा रंगों को प्रीसेट के रूप में सहेजें';

  @override
  String get themeCustomColorPickerAllTabs => 'कस्टम रंग पिकर (सभी टैब)';

  @override
  String themeCustomColorPickerTab(String tab) {
    return 'कस्टम रंग पिकर ($tab टैब)';
  }

  @override
  String get themeColorPickerHelp =>
      'HSV स्पेक्ट्रम और हेक्स रंग पिकर खोलने के लिए कोई भूमिका चुनें।';

  @override
  String themeColorRoleLabel(String role) {
    return '$role रंग';
  }

  @override
  String themeColorValueDescription(String description, String value) {
    return '$description • $value';
  }

  @override
  String get themeAccentColorRole => 'एक्सेंट';

  @override
  String get themeAccentColorDescription => 'बटन, हाइलाइट और सक्रिय बैज';

  @override
  String get themeBackgroundColorRole => 'पृष्ठभूमि';

  @override
  String get themeBackgroundColorDescription => 'पेज कैनवस की पृष्ठभूमि';

  @override
  String get themeCardColorRole => 'कार्ड';

  @override
  String get themeCardColorDescription => 'कंटेनर, टाइल और साइडबार';

  @override
  String get themeChartColorRole => 'चार्ट';

  @override
  String get themeChartColorDescription => 'ग्राफ़ और अन्य एक्सेंट';

  @override
  String themeResetTabToGlobalPalette(String tab) {
    return '$tab टैब को वैश्विक पैलेट पर रीसेट करें';
  }

  @override
  String get themePresetEmeraldGreen => 'पन्ना हरा';

  @override
  String get themePresetCoralDarkGlass => 'कोरल डार्क ग्लास';

  @override
  String get themePresetRoseLatte => 'रोज़ लैटे';

  @override
  String get themePresetOceanTeal => 'ओशन टील';

  @override
  String get themePresetMidnight => 'मिडनाइट';

  @override
  String get themePresetSoftWarmGlass => 'सॉफ्ट वार्म ग्लास';

  @override
  String get themeLayoutCleanBentoLabel => 'सुव्यवस्थित बेंटो';

  @override
  String get themeLayoutCleanBentoSubtitle =>
      'खुला ग्रिड, आँकड़ा टाइलें और खर्च डोनट';

  @override
  String get themeLayoutPortalGlassLabel => 'पोर्टल ग्लास';

  @override
  String get themeLayoutPortalGlassSubtitle =>
      'मुख्य KPI, प्रगति रिंग और बढ़ते बार';

  @override
  String get themeLayoutAnalyticsSuiteLabel => 'विश्लेषण सूट';

  @override
  String get themeLayoutAnalyticsSuiteSubtitle =>
      'मल्टी-सीरीज़ क्षेत्र, गेज और स्टैक्ड बार';

  @override
  String get themeLayoutSplitSummaryLabel => 'विभाजित सारांश पैनल';

  @override
  String get themeLayoutSplitSummarySubtitle =>
      'मुख्य कैनवस और दाईं ओर स्थिर बैलेंस व बजट पैनल';

  @override
  String get themeSidebarCollapsibleFlyOutLabel =>
      'सिमटने वाला ग्लास फ्लाई-आउट';

  @override
  String get themeSidebarCollapsibleFlyOutSubtitle =>
      'फैलता मेनू, बैज और होवर सबमेनू';

  @override
  String get themeSidebarFloatingPillAccordionLabel => 'फ्लोटिंग पिल अकॉर्डियन';

  @override
  String get themeSidebarFloatingPillAccordionSubtitle =>
      'फ्लोटिंग ग्लास रेल, स्लाइडिंग हाइलाइट और इनलाइन ड्रॉपडाउन';

  @override
  String themeColorPickerTitle(String component) {
    return '$component रंग चुनें';
  }

  @override
  String get themeColorPickerHexLabel => 'हेक्स कोड';

  @override
  String get themeColorPickerSample => 'नमूना Aa';

  @override
  String get themeColorPickerQuickPalette => 'त्वरित रंग पैलेट';

  @override
  String get themeColorPickerApply => 'रंग लागू करें';

  @override
  String get themeSwitchDashboardLayoutTooltip => 'डैशबोर्ड लेआउट और रंग बदलें';

  @override
  String get txDetectorIgnoredMessage =>
      'अनदेखा किया गया: यह मान्य डेबिट/क्रेडिट संदेश नहीं है, ऐप चैनल बंद है या यह डुप्लिकेट है।';

  @override
  String get txDetectorTitle => 'SMS और नोटिफ़िकेशन ऑटो-डिटेक्ट';

  @override
  String get txDetectorDesktopNotice =>
      'लाइव SMS BroadcastReceiver और NotificationListenerService Android पर नेटिव रूप से चलते हैं। नीचे ऐप नियम कॉन्फ़िगर करें और 3-विकल्प पहचान प्रक्रिया जाँचें।';

  @override
  String get txDetectorEnableTitle => 'ऑटो-डिटेक्शन चालू करें';

  @override
  String get txDetectorEnableSubtitle =>
      'योग्य बैंक SMS और भुगतान नोटिफ़िकेशन अपने आप पहचानें';

  @override
  String get txDetectorSmsPermissionTitle => 'Android SMS अनुमति';

  @override
  String get txDetectorSmsPermissionGranted =>
      'अनुमति मिली — बैंक डेबिट/क्रेडिट SMS सुन रहा है';

  @override
  String get txDetectorSmsPermissionPrompt =>
      'RECEIVE_SMS / READ_SMS अनुमति देने के लिए टैप करें';

  @override
  String get txDetectorAvailableOnAndroid => 'Android बिल्ड पर उपलब्ध';

  @override
  String get txDetectorGrantButton => 'अनुमति दें';

  @override
  String get txDetectorNotificationAccessTitle =>
      'भुगतान ऐप नोटिफ़िकेशन एक्सेस';

  @override
  String get txDetectorNotificationAccessEnabled =>
      'Android नोटिफ़िकेशन एक्सेस में सक्षम';

  @override
  String get txDetectorNotificationAccessPrompt =>
      'Android नोटिफ़िकेशन एक्सेस में MyMoney सक्षम करें';

  @override
  String get txDetectorSettingsButton => 'सेटिंग';

  @override
  String get txDetectorAppChannelControls => 'हर ऐप और चैनल के नियंत्रण';

  @override
  String get txDetectorTestPrompt => 'पहचान पॉपअप जाँचें';

  @override
  String get txDetectorSourceAppSmsLabel => 'सोर्स ऐप / SMS';

  @override
  String get txDetectorBankSms => 'बैंक SMS';

  @override
  String get txDetectorSampleBodyLabel => 'नमूना SMS / नोटिफ़िकेशन संदेश';

  @override
  String get txDetectorParsePromptButton =>
      'पार्स करें और 3-विकल्प पॉपअप दिखाएँ';

  @override
  String txDetectorRecentHistory(int count) {
    return 'हाल की पहचान का इतिहास ($count)';
  }

  @override
  String get txDetectorNoHistory =>
      'अभी तक कोई SMS या नोटिफ़िकेशन अलर्ट दर्ज नहीं हुआ।';

  @override
  String txDetectorHistoryStatus(String status) {
    return 'स्थिति: $status';
  }

  @override
  String get txDetectorStatusPending => 'लंबित';

  @override
  String get txDetectorStatusAutoFed => 'अपने आप जोड़ा गया';

  @override
  String get txDetectorStatusEditedSaved => 'संपादन के बाद सहेजा गया';

  @override
  String get txDetectorStatusIgnored => 'अनदेखा किया गया';

  @override
  String get txDetectorStatusMerged => 'मिलाया गया';

  @override
  String get analysisOverallIncomeVsExpenses => 'कुल आय बनाम खर्च';

  @override
  String get analysisOverallIncome => 'कुल आय';

  @override
  String get analysisOverallExpensesInclBuy => 'कुल खर्च (खरीद सहित)';

  @override
  String get analysisCardsAccountsBreakdown => 'कार्ड और खातों का विवरण';

  @override
  String get analysisCardsAccountsSubtitle =>
      'कार्ड/खाते के अनुसार शेष, आय, खर्च और ट्रांसफ़र (ट्रांसफ़र कुल शेष नहीं बदलते)।';

  @override
  String analysisIncomeAmount(String value) {
    return 'आय: $value';
  }

  @override
  String analysisSpentAmount(String value) {
    return 'खर्च: $value';
  }

  @override
  String analysisTransferOutAmount(String value) {
    return 'बाहर ट्रांसफ़र: $value';
  }

  @override
  String get analysisNoExpenseCategories =>
      'अभी कोई खर्च श्रेणी नहीं है। विवरण देखने के लिए लेन-देन जोड़ें।';

  @override
  String get analysisNoAccountActivity =>
      'कार्ड या खाते की कोई गतिविधि दर्ज नहीं है।';

  @override
  String get analysisCategoryBreakdown => 'श्रेणीवार विवरण';

  @override
  String chartHistogramTitle(String scope) {
    return 'हिस्टोग्राम • खर्च राशि का वितरण ($scope)';
  }

  @override
  String chartHistogramSubtitle(int count) {
    return 'लेन-देन राशि का $count वर्गों में वितरण, सटीक संख्या सहित';
  }

  @override
  String get chartHistogramEmpty =>
      'हिस्टोग्राम के लिए कोई खर्च लेन-देन नहीं है।';

  @override
  String chartWeekdayTitle(String scope) {
    return 'सप्ताह के दिन का पैटर्न • दिनवार खर्च ($scope)';
  }

  @override
  String get chartWeekdaySubtitle =>
      'सोमवार–शुक्रवार बनाम सप्ताहांत (शनिवार–रविवार), सक्रिय दिनों में खर्च की तीव्रता';

  @override
  String get chartInteractiveLabel => 'इंटरैक्टिव चार्ट';

  @override
  String chartTitleLabel(String title) {
    return '$title चार्ट';
  }

  @override
  String chartBandLabel(int index) {
    return 'खंड $index';
  }

  @override
  String get chartRangeLabel => 'सीमा';

  @override
  String get chartTransactionsLabel => 'लेन-देन';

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
    return '$count डेटा बिंदु';
  }

  @override
  String chartSelectedDataPoint(int index, int total) {
    return 'डेटा बिंदु $index / $total';
  }

  @override
  String get chartPointNavigationHint =>
      'चार्ट देखने के लिए पिछले और अगले डेटा बिंदु के सुलभता विकल्प चुनें।';

  @override
  String get chartSelectPreviousPoint => 'पिछला डेटा बिंदु चुनें';

  @override
  String get chartSelectNextPoint => 'अगला डेटा बिंदु चुनें';

  @override
  String get marketWatchSubtitleLocalized =>
      'भारतीय सोना और चाँदी • संकेतात्मक व्यापार योग्य दरें';

  @override
  String get marketSearchChartsHint =>
      'स्टॉक, ETF, सोना, चाँदी या ताँबे के ग्राफ़ खोजें...';

  @override
  String get marketSearchRatesHint =>
      'स्टॉक, ETF, सोना, चाँदी या ताँबे की लाइव दरें खोजें...';

  @override
  String get marketClearSearch => 'खोज साफ़ करें';

  @override
  String marketViewGraph(String asset) {
    return '$asset • ग्राफ़ देखें';
  }

  @override
  String marketLoadChart(String symbol) {
    return '\"$symbol\" चार्ट लोड करें';
  }

  @override
  String get marketRefreshPrices => 'दरें रीफ़्रेश करें';

  @override
  String get marketAutoRefresh => 'स्वचालित रीफ़्रेश';

  @override
  String get marketRefreshAutomatic => 'स्वचालित (6 घंटे)';

  @override
  String marketRefreshEveryHours(int hours) {
    return 'हर $hours घंटे';
  }

  @override
  String get marketCheckingLatestPrices => 'नवीनतम दरें जाँची जा रही हैं…';

  @override
  String get marketManualRefreshAvailable => 'मैन्युअल रीफ़्रेश उपलब्ध है';

  @override
  String marketNextManualRefresh(int seconds) {
    return 'अगला मैन्युअल रीफ़्रेश $seconds सेकंड में';
  }

  @override
  String get marketLastUpdatedUnavailable => 'अंतिम अपडेट: अभी उपलब्ध नहीं';

  @override
  String marketLastUpdated(String date) {
    return 'अंतिम अपडेट: $date';
  }

  @override
  String marketNextAutomaticCheck(String date) {
    return 'अगली स्वचालित जाँच: $date';
  }

  @override
  String get marketSourceDisclaimer =>
      'स्रोत: OroPocket का सार्वजनिक मूल्य फ़ीड। दरें INR प्रति ग्राम हैं और खरीद दर पर GST से पहले की हैं। ये प्रकाशित व्यापार योग्य दरें हैं, शहर-विशिष्ट खुदरा दरें या वैश्विक स्पॉट बेंचमार्क नहीं। स्रोत अनुपलब्ध होने पर सहेजी गई दरें दिखाई देती रहेंगी।';

  @override
  String get marketSavedQuote => 'सहेजी गई दर';

  @override
  String get marketNoSavedQuote => 'कोई सहेजी गई दर नहीं';

  @override
  String get marketStaleQuote => 'पुरानी दर';

  @override
  String get marketNoSavedQuoteYet => 'अभी कोई दर सहेजी नहीं गई';

  @override
  String marketLastSavedPrice(String date) {
    return 'अंतिम सहेजी गई दर: $date';
  }

  @override
  String get marketPhysicalCopperTitle => 'भौतिक ताँबा — LME कैथोड बेंचमार्क';

  @override
  String get marketCopperGradeSourceLine =>
      'ग्रेड-A ताँबा कैश • संकेतात्मक INR/kg • Westmetall LME + Frankfurter FX';

  @override
  String get marketRefreshCopperBenchmark => 'ताँबा बेंचमार्क रीफ़्रेश करें';

  @override
  String marketLmePublicationDate(String date) {
    return 'LME प्रकाशन तिथि: $date';
  }

  @override
  String get marketCopperBenchmarkDisclaimer =>
      'वैश्विक LME कैश-सेटलमेंट बेंचमार्क को Frankfurter USD/INR से बदला गया है। यह स्थानीय ताँबा स्क्रैप दरों से अलग है; भारत प्रीमियम, GST और ढुलाई शामिल नहीं हैं।';

  @override
  String get marketDailyBenchmarkHistory => 'दैनिक बेंचमार्क इतिहास';

  @override
  String marketSavedRecords(int count) {
    return '$count रिकॉर्ड सहेजे गए';
  }

  @override
  String get marketCopperHistoryEmpty =>
      'अभी इतिहास नहीं है। पहला रिकॉर्ड सहेजने के लिए रीफ़्रेश करें।';

  @override
  String get marketCopperNoSavedBenchmark => 'अभी कोई बेंचमार्क सहेजा नहीं गया';

  @override
  String marketCopperBenchmarkUpdated(int count, String date) {
    return '$count दैनिक रिकॉर्ड अपडेट हुए। नवीनतम LME तिथि: $date';
  }

  @override
  String get marketCopperBenchmarkUnavailable =>
      'स्रोत अस्थायी रूप से अनुपलब्ध है; अंतिम सहेजी गई कीमत और तारीख रखी गई है।';

  @override
  String get marketCopperBenchmarkLoadError =>
      'सहेजा गया ताँबा बेंचमार्क लोड नहीं हो सका।';

  @override
  String get marketCopperRefreshError =>
      'ताँबा बेंचमार्क रीफ़्रेश नहीं हो सका।';

  @override
  String get marketScrapTitle => 'ताँबा और स्क्रैप बाज़ार';

  @override
  String get marketReloadSavedRates => 'सहेजी गई दरें फिर से लोड करें';

  @override
  String get marketSelectCity => 'शहर चुनें';

  @override
  String get marketSelectMarketCity => 'बाज़ार का शहर चुनें';

  @override
  String get marketSearchIndianCity => 'भारतीय शहर खोजें';

  @override
  String marketUpdatedMaterialRates(int count) {
    return '$count सामग्री दरें अपडेट हुईं; स्थानीय दरें और भारत-व्यापी स्टेनलेस बेंचमार्क स्रोत के साथ दिखाए गए हैं।';
  }

  @override
  String get marketNoSupportedMetalQuotes =>
      'स्रोत ने कोई समर्थित धातु दर नहीं दी।';

  @override
  String get marketSourceUnavailableSavedQuotes =>
      'बाज़ार स्रोत अस्थायी रूप से अनुपलब्ध है; अंतिम सहेजी गई दरें दिखाई जा रही हैं।';

  @override
  String get marketCopperScrap => 'ताँबा स्क्रैप';

  @override
  String get marketIronScrap => 'लोहा स्क्रैप';

  @override
  String get marketSteelScrap => 'स्टील स्क्रैप';

  @override
  String get marketIronSteelScrap => 'लोहा / स्टील स्क्रैप';

  @override
  String get marketAluminiumScrap => 'एल्युमिनियम स्क्रैप';

  @override
  String get marketBrassScrap => 'पीतल स्क्रैप';

  @override
  String get marketZincScrap => 'जस्ता स्क्रैप';

  @override
  String get marketLeadScrap => 'सीसा स्क्रैप';

  @override
  String get marketNickelScrap => 'निकेल स्क्रैप';

  @override
  String get marketStainlessSteelScrap => 'स्टेनलेस स्टील स्क्रैप';

  @override
  String get marketFresh => 'ताज़ा';

  @override
  String get marketDelayed => 'विलंबित';

  @override
  String get marketStale => 'पुरानी';

  @override
  String marketFreshnessWithDate(String status, String date) {
    return '$status • $date';
  }

  @override
  String get marketNoVerifiedQuoteSaved => 'कोई सत्यापित दर सहेजी नहीं गई';

  @override
  String get marketNoQuote => 'कोई दर नहीं';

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
      'National Recycling (प्रकाशित रीसाइक्लर खरीद दर)';

  @override
  String marketPublishedRange(String low, String high) {
    return 'प्रकाशित सीमा: ₹$low–₹$high / kg';
  }

  @override
  String get marketIronSteelRateDisclaimer =>
      'दिखाई गई दर संकेतात्मक मध्य दर है। अंतिम दर ग्रेड, मात्रा और निरीक्षण पर निर्भर करती है।';

  @override
  String get marketStainlessBenchmarkDisclaimer =>
      'भारत-व्यापी संकेतात्मक बेंचमार्क; शहर-विशिष्ट रीसाइक्लर ऑफ़र नहीं।';

  @override
  String get marketMoreScrapCategoriesHistory =>
      'और स्क्रैप श्रेणियाँ और इतिहास';

  @override
  String get marketScrapCategoriesSubtitle =>
      'पीतल, एल्युमिनियम, जस्ता, सीसा, निकेल, लोहा/स्टील और सहेजा इतिहास';

  @override
  String get marketScrapRates => 'स्क्रैप दरें';

  @override
  String get marketScrapRatesSubtitle =>
      'श्रेणी और ग्रेड के अनुसार रीसाइक्लर दरें • INR/kg';

  @override
  String get marketSavedHistory => 'सहेजा इतिहास';

  @override
  String get marketUnknownDate => 'अज्ञात तारीख';

  @override
  String get marketUnknownSource => 'अज्ञात स्रोत';

  @override
  String get marketNoScrapQuoteDisclaimer =>
      'इस सेवा क्षेत्र के लिए कोई सत्यापित ताँबा/स्क्रैप दर सहेजी नहीं गई है। केवल प्रकाशित स्रोत दरें दिखाई जाती हैं; असमर्थित कीमतों का अनुमान नहीं लगाया जाता।';

  @override
  String get marketNoSavedScrapRate =>
      'इस सेवा क्षेत्र के लिए कोई सत्यापित दर सहेजी नहीं गई।';

  @override
  String get marketNoHistoryYet =>
      'अभी कोई सहेजा हुआ मूल्य इतिहास उपलब्ध नहीं है।';

  @override
  String get marketCopperNoQuote =>
      'अभी ताँबा/स्क्रैप की कोई कीमत सहेजी नहीं गई।';

  @override
  String get marketSourceUpdated =>
      'स्रोत: National Recycling (प्रकाशित रीसाइक्लर खरीद दर)';

  @override
  String get syncStatusSyncing => 'सिंक हो रहा है…';

  @override
  String get syncStatusSynced => 'सिंक हो गया';

  @override
  String get syncStatusOfflineQueued => 'ऑफ़लाइन — कतार में';

  @override
  String get syncStatusPaused => 'सिंक रुका हुआ है';

  @override
  String marketCopperSourceDetails(
    String source,
    String cash,
    String threeMonth,
    String fx,
    String date,
  ) {
    return '$source; कैश $cash USD/t$threeMonth; USD/INR $fx; FX तारीख $date। यह केवल संकेतात्मक बेंचमार्क है; भारत प्रीमियम, GST और ढुलाई शामिल नहीं हैं।';
  }

  @override
  String get marketHistoricalAnalysis => 'ऐतिहासिक बाज़ार विश्लेषण';

  @override
  String get marketHistoricalAnalysisSubtitle => 'चार्ट, तुलना और मूल्य इतिहास';

  @override
  String get marketSearchGoldSubtitle => 'भारतीय बुलियन की लाइव दर और चार्ट';

  @override
  String get marketSearchSilverSubtitle => 'भारतीय चाँदी की लाइव दर और चार्ट';

  @override
  String get marketSearchPhysicalCopper => 'भौतिक ताँबा';

  @override
  String get marketSearchPhysicalCopperSubtitle =>
      'LME/INR ताँबा बेंचमार्क और चार्ट';

  @override
  String get marketSearchEtfSubtitle => 'Groww ETF की लाइव दर और कैंडल चार्ट';

  @override
  String analysisInvestmentCategory(String category) {
    return 'निवेश • $category';
  }

  @override
  String analysisTransferInAmount(String value) {
    return 'अंदर ट्रांसफ़र: $value';
  }

  @override
  String get syncErrorAuthentication =>
      'सिंक रुका हुआ है: सुरक्षित रूप से दोबारा जुड़ने के लिए साइन आउट करके फिर साइन इन करें।';

  @override
  String get syncErrorRateLimit =>
      'सिंक रुका हुआ है: बहुत अधिक अनुरोध हुए। कृपया थोड़ी देर बाद प्रयास करें।';

  @override
  String get syncErrorGeneric =>
      'सिंक रुका हुआ है: इस डिवाइस पर आपका डेटा सुरक्षित है। थोड़ी देर बाद फिर प्रयास करें।';

  @override
  String get lendingLoadError =>
      'उधार के रिकॉर्ड लोड नहीं हो सके। कृपया फिर से कोशिश करें।';

  @override
  String get calendarTitle => 'कैलेंडर';

  @override
  String get calendarDescription =>
      'नकदी प्रवाह और निवेश गतिविधि देखने के लिए किसी तारीख़ पर टैप करें।';

  @override
  String get calendarToday => 'आज';

  @override
  String get calendarPreviousMonth => 'पिछला महीना';

  @override
  String get calendarNextMonth => 'अगला महीना';

  @override
  String get calendarMonthSummary => 'महीने का सारांश';

  @override
  String get calendarIncome => 'आय';

  @override
  String get calendarExpenses => 'खर्च';

  @override
  String get calendarInvestmentBuy => 'निवेश खरीद';

  @override
  String get calendarInvestmentSell => 'निवेश बिक्री';

  @override
  String get calendarNetMovement => 'शुद्ध गतिविधि';

  @override
  String get calendarOneTransaction => '1 लेन-देन';

  @override
  String calendarTransactionCount(int count) {
    return '$count लेन-देन';
  }

  @override
  String get calendarNoTransactions => 'इस तारीख़ पर कोई लेन-देन नहीं है।';

  @override
  String get termsVersion => 'संस्करण 2.0 · प्रभावी 29 दिसंबर 2026';

  @override
  String get termsScreenTitle => 'नियम एवं शर्तें';

  @override
  String get termsIntro =>
      'MyMoney का उपयोग करने से पहले कृपया इन नियम एवं शर्तों को ध्यानपूर्वक पढ़ें। ऐप इंस्टॉल करने, खाता बनाने या किसी भी सुविधा का उपयोग करने से आप इन शर्तों से सहमत होते हैं।';

  @override
  String get termsSection1Title => '1. सेवा की प्रकृति एवं गैर-विनियमित स्थिति';

  @override
  String get termsSection1Body =>
      'MyMoney एक व्यक्तिगत वित्त ट्रैकिंग, बजटिंग और जानकारीपूर्ण टूल है। यह कोई बैंक, NBFC, पेमेंट एग्रीगेटर, SEBI-पंजीकृत निवेश सलाहकार, ब्रोकर या कर/कानूनी प्राधिकरण नहीं है।';

  @override
  String get termsSection2Title =>
      '2. कोई वित्तीय, निवेश, कर या कानूनी सलाह नहीं';

  @override
  String get termsSection2Body =>
      'MyMoney में दिखाई गई कोई भी सामग्री, सुझाव, चार्ट, कैलकुलेटर परिणाम या AI उत्तर पेशेवर वित्तीय, निवेश, कर या कानूनी सलाह नहीं हैं। किसी भी निर्णय से पहले योग्य सलाहकार से परामर्श करें।';

  @override
  String get termsSection3Title =>
      '3. बाज़ार डेटा, कमोडिटी बेंचमार्क और बाहरी स्रोत';

  @override
  String get termsSection3Body =>
      'बाज़ार दरें, चार्ट और कमोडिटी बेंचमार्क निःशुल्क/सार्वजनिक तृतीय-पक्ष स्रोतों से लिए जाते हैं। इनमें देरी, रुकावट या त्रुटि संभव है।';

  @override
  String get termsSection4Title =>
      '4. स्टेटमेंट/CAS आयात, OCR स्कैन और AI सहायक';

  @override
  String get termsSection4Body =>
      'बैंक स्टेटमेंट पार्सिंग (PDF/CSV), CAS आयात, OCR बिल स्कैन, SMS ऑटो-डिटेक्ट और AI उत्तर स्वचालित सहायता हैं। कृपया सभी प्रविष्टियों का आधिकारिक स्टेटमेंट से मिलान करें।';

  @override
  String get termsSection5Title =>
      '5. RBI भुगतान-सुरक्षा और ब्याज/मुआवज़ा अनुमानक';

  @override
  String get termsSection5Body =>
      'विफल भुगतान समय-सीमा और ब्याज/मुआवज़ा अनुमान केवल जानकारीपूर्ण हैं। कृपया आधिकारिक RBI परिपत्रों और बैंक शिकायत चैनलों से पुष्टि करें।';

  @override
  String get termsSection6Title =>
      '6. लोकल-फर्स्ट स्टोरेज (mymoney.db), क्लाउड सिंक और बैकअप';

  @override
  String get termsSection6Body =>
      'MyMoney स्थानीय SQLite डेटाबेस (mymoney.db) पर कार्य करता है। वैकल्पिक क्लाउड सिंक तृतीय-पक्ष सर्वर पर निर्भर है। महत्वपूर्ण रिकॉर्ड का स्वतंत्र बैकअप अवश्य रखें।';

  @override
  String get termsSection7Title =>
      '7. डिवाइस सुरक्षा, क्रेडेंशियल और तृतीय-पक्ष सेवाएँ';

  @override
  String get termsSection7Body =>
      'अपने डिवाइस, ऐप लॉक, पासवर्ड और बैकअप की सुरक्षा की ज़िम्मेदारी आपकी है। बाहरी सेवाओं की उपलब्धता या नीति परिवर्तन पर MyMoney का नियंत्रण नहीं है।';

  @override
  String get permissionNotificationsTitle => 'सूचनाएँ';

  @override
  String get permissionNotificationsRationale =>
      'बजट सीमा, ऑटोपे डेबिट और उधार की देय तारीख़ों के समय पर अलर्ट पाएँ।';

  @override
  String get permissionSmsTitle => 'SMS / सूचना लिसनर';

  @override
  String get permissionSmsRationale =>
      'Android पर UPI और बैंक लेन-देन अलर्ट अपने-आप पहचानें ताकि खर्च दर्ज करना न छूटे। यह प्रक्रिया पूरी तरह डिवाइस पर होती है।';

  @override
  String get permissionOverlayTitle => 'अन्य ऐप्स के ऊपर दिखाएँ';

  @override
  String get permissionOverlayRationale =>
      'Android पर भुगतान पूरा होते ही तेज़ी से प्रविष्टि जोड़ने का छोटा संकेत दिखाएँ।';

  @override
  String get permissionCameraTitle => 'कैमरा (बिल स्कैन OCR)';

  @override
  String get permissionCameraRationale =>
      'कागज़ी रसीदें और चालान स्कैन करके व्यापारी, कुल राशि और मदें निकालें।';

  @override
  String get permissionLocationTitle => 'स्थान (क्षेत्रीय डिफ़ॉल्ट)';

  @override
  String get permissionLocationRationale =>
      'केवल आपकी पसंदीदा क्षेत्रीय भाषा (अंग्रेज़ी, हिंदी, मराठी) और डिफ़ॉल्ट मुद्रा सुझाने के लिए उपयोग होता है। साझा नहीं किया जाता।';

  @override
  String permissionStepProgress(int step, int total) {
    return 'चरण $step / $total';
  }

  @override
  String get permissionDontAskAgain => 'फिर न पूछें';

  @override
  String get permissionNotNow => 'अभी नहीं';

  @override
  String get permissionAllow => 'अनुमति दें';

  @override
  String get newsBackTooltip => 'वापस';

  @override
  String get newsRefreshingTooltip => 'समाचार रीफ़्रेश हो रहे हैं';

  @override
  String get newsRefreshTooltip => 'समाचार रीफ़्रेश करें';

  @override
  String get newsFeedEnabledDescription =>
      'साइबर धोखाधड़ी अलर्ट, ठगी, दैनिक वित्त और RBI अपडेट';

  @override
  String get newsFeedDisabledDescription =>
      'बंद · बैकग्राउंड में समाचार नहीं लाए जाते';

  @override
  String get newsFeedTurnedOff => 'वित्त समाचार बंद हैं';

  @override
  String get newsFeedTurnedOffDescription =>
      'संक्षिप्त भारतीय वित्त समाचार देखने के लिए इसे कभी भी चालू करें।';

  @override
  String get newsTurnOnFeed => 'वित्त समाचार चालू करें';

  @override
  String get newsUnavailable =>
      'समाचार अभी उपलब्ध नहीं हैं। कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get newsRefreshShowingSaved =>
      'रीफ़्रेश नहीं हो सका। अंतिम सहेजी गई सुर्खियाँ दिखाई जा रही हैं।';

  @override
  String get newsCouldNotOpenArticle => 'यह लेख नहीं खुल सका।';

  @override
  String get newsJustNow => 'अभी';

  @override
  String newsMinutesAgo(int count) {
    return '$count मिनट पहले';
  }

  @override
  String newsHoursAgo(int count) {
    return '$count घंटे पहले';
  }

  @override
  String newsDaysAgo(int count) {
    return '$count दिन पहले';
  }

  @override
  String newsMonthsAgo(int count) {
    return '$count महीने पहले';
  }

  @override
  String get newsCategoryAll => 'सभी';

  @override
  String get newsCategoryScamAlerts => 'ठगी अलर्ट';

  @override
  String get newsCategoryCyberCrime => 'साइबर अपराध';

  @override
  String get newsCategoryFinance => 'वित्त';

  @override
  String get newsCategoryRbiPolicy => 'RBI और नीति';

  @override
  String get newsBadgeScamAlert => 'ठगी अलर्ट';

  @override
  String get newsBadgeCyber => 'साइबर';

  @override
  String newsUpdatedAt(String time) {
    return 'अपडेट: $time';
  }

  @override
  String get newsLoadingHeadlines => 'नवीनतम सुर्खियाँ लोड हो रही हैं…';

  @override
  String get newsNoSavedHeadlines =>
      'अभी कोई सुर्खी सहेजी नहीं गई। ऑनलाइन होने पर रीफ़्रेश करें।';

  @override
  String get newsNoCategoryHeadlines => 'इस श्रेणी में अभी कोई सुर्खी नहीं है।';

  @override
  String get newsDisclaimer =>
      'समाचार लिंक प्रकाशक की वेबसाइट खोलते हैं। सुर्खियाँ केवल जानकारी के लिए हैं, निवेश सलाह नहीं।';

  @override
  String coinsWalletTooltip(int count) {
    return 'MyMoney कॉइन्स वॉलेट ($count कॉइन)';
  }

  @override
  String coinsWalletEarnDescription(int count) {
    return 'हर अलग बिल स्कैन करने पर +$count कॉइन कमाएँ';
  }

  @override
  String get coinsWalletBalanceLabel => 'मौजूदा बैलेंस';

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
      'रिवॉर्ड और रिडेम्पशन आगे के अपडेट में आएँगे — बिल स्कैन करके कॉइन जमा करते रहें!';

  @override
  String get coinsWalletHistoryTitle => 'कॉइन इतिहास';

  @override
  String coinsWalletNoCoinsYet(int count) {
    return 'अभी कॉइन नहीं हैं। पहला +$count कॉइन पाने के लिए बिल स्कैन करें!';
  }

  @override
  String get assistantClearChat => 'चैट मिटाएँ';

  @override
  String get assistantInformationalNotice =>
      'यह केवल जानकारी के लिए है—अपने रिकॉर्ड दोबारा जाँचें। संक्षिप्त वित्तीय सारांश और आपका प्रश्न केवल कॉन्फ़िगर होने पर सर्वर सहायक को भेजे जाते हैं; अन्यथा जवाब स्थानीय विश्लेषक देता है।';

  @override
  String get assistantInputHint => 'अपने सहेजे गए वित्त के बारे में पूछें…';

  @override
  String get assistantSendMessage => 'संदेश भेजें';

  @override
  String get assistantTermsAndRisk => 'नियम और जोखिम प्रकटीकरण';

  @override
  String get assistantWelcomeTitle => 'मैं आपकी क्या मदद करूँ?';

  @override
  String get assistantWelcomeDescription =>
      'अपने हाल के खर्च, मासिक कुल, बजट, बैलेंस या पोर्टफ़ोलियो के बारे में पूछें।';

  @override
  String get assistantLiveStatus => 'लाइव AI';

  @override
  String get assistantLocalStatus => 'स्थानीय विश्लेषक';

  @override
  String get assistantLiveConnected => 'लाइव AI से जुड़ा है';

  @override
  String assistantLiveConnectedModel(String model) {
    return 'लाइव AI से जुड़ा है ($model)';
  }

  @override
  String get assistantLocalAnalyzerTooltip =>
      'डिवाइस पर स्थानीय विश्लेषक उपयोग हो रहा है';

  @override
  String get assistantCopyReply => 'जवाब कॉपी करें';

  @override
  String get assistantReplyCopied => 'जवाब कॉपी हो गया';

  @override
  String get assistantPromptSpending => 'मेरे खर्च का विश्लेषण करें';

  @override
  String get assistantPromptMonthlyBreakdown => 'मेरा मासिक विवरण दिखाएँ';

  @override
  String get assistantPromptSavingsRate => 'मेरी बचत दर जाँचें';

  @override
  String get assistantPromptBudgetComparison =>
      'बजट और वास्तविक खर्च की तुलना करें';

  @override
  String get assistantPromptEmergencyRunway =>
      'आपातकालीन बचत कितने समय चलेगी, बताएँ';

  @override
  String get assistantPromptUpcomingAutopays => 'आने वाले ऑटोपे देखें';

  @override
  String get assistantPromptRefunds => 'रिफ़ंड जाँचें';

  @override
  String get assistantPromptMetalPrices => 'सोना, चाँदी और ताँबे के भाव';

  @override
  String get assistantPromptSaveMore => 'मैं और बचत कैसे करूँ?';

  @override
  String get assistantPromptPlanAmount => 'मेरे ₹10 लाख की योजना बनाएँ';

  @override
  String get assistantThinking => 'सोच रहा है';

  @override
  String get cardOffersHeading => 'कार्ड ऑफ़र और पॉइंट्स ऑप्टिमाइज़र';

  @override
  String get cardOffersDescription =>
      'छूट, लाउंज सुविधा, शुल्क छूट और रिवॉर्ड पॉइंट्स के सर्वोत्तम रिडेम्पशन विकल्प देखें।';

  @override
  String get cardOffersCardLabel => 'आपके पास कौन-सा कार्ड है?';

  @override
  String get cardOffersCardHint => 'उदाहरण: HDFC Regalia Gold, SBI Cashback';

  @override
  String get cardOffersPointsLabel => 'मौजूदा रिवॉर्ड पॉइंट्स (वैकल्पिक)';

  @override
  String get cardOffersPointsHint => 'उदाहरण: 12500';

  @override
  String get cardOffersLookupLoading => 'लाइव लाभ देखे जा रहे हैं…';

  @override
  String get cardOffersLookup => 'ऑफ़र और बेहतर रिडेम्पशन खोजें';

  @override
  String get cardOffersSavedCards => 'आपके सहेजे गए कार्ड';

  @override
  String get cardOffersDisclaimer =>
      'ऑफ़र और रिडेम्पशन नियम बदल सकते हैं — लेन-देन से पहले अपने बैंक से पुष्टि करें।';

  @override
  String get cardOffersWebGrounded => 'वेब स्रोतों पर आधारित';

  @override
  String get cardOffersLiveAi => 'लाइव AI';

  @override
  String get cardOffersOfflineGuide => 'ऑफ़लाइन मार्गदर्शिका';

  @override
  String get cardOffersHowToAvail => 'लाभ कैसे लें';

  @override
  String get cardOffersSources => 'स्रोत';

  @override
  String get cardOffersInvalidCard => 'कार्ड का मान्य नाम दर्ज करें।';

  @override
  String get studentOffersOpenSource => 'studentoffers.co खोलें';

  @override
  String get studentOffersHeading => 'चुनी हुई छात्र छूट';

  @override
  String studentOffersResultCount(int shown, int total) {
    return '$shown में से $total';
  }

  @override
  String studentOffersSnapshotNotice(String date) {
    return 'studentoffers.co से ऑफ़लाइन स्नैपशॉट ($date)। .edu / कॉलेज ईमेल से पात्रता की पुष्टि करें।';
  }

  @override
  String get studentOffersSearchHint => 'GitHub, Notion, AI टूल, क्लाउड खोजें…';

  @override
  String get studentOffersClearSearch => 'खोज मिटाएँ';

  @override
  String studentOffersNoMatches(String query) {
    return '“$query” से कोई ऑफ़र मेल नहीं खाता।';
  }

  @override
  String get studentOffersAllCategory => 'सभी';

  @override
  String get studentOffersCategoryAi => 'AI और मशीन लर्निंग';

  @override
  String get studentOffersCategoryDeveloperTools => 'डेवलपर टूल';

  @override
  String get studentOffersCategoryDesign => 'डिज़ाइन और रचनात्मकता';

  @override
  String get studentOffersCategoryEducation => 'शिक्षा और सीखना';

  @override
  String get studentOffersCategoryMedia => 'मीडिया और मनोरंजन';

  @override
  String get studentOffersCategoryProductivity => 'उत्पादकता';

  @override
  String get studentOffersCategoryScience => 'विज्ञान और शोध';

  @override
  String get studentOffersCategorySecurity => 'सुरक्षा और गोपनीयता';

  @override
  String get studentOffersCategoryShopping => 'खरीदारी और जीवनशैली';

  @override
  String get studentOffersCategoryMemberships => 'छात्र सदस्यताएँ';

  @override
  String get studentOffersCategoryTravel => 'यात्रा और वित्त';

  @override
  String get studentOffersGlobal => 'विश्वव्यापी';

  @override
  String get studentOffersLimitedCountries => 'चुनिंदा देशों में';

  @override
  String get studentOffersLimitedUniversities => 'चुनिंदा विश्वविद्यालयों में';

  @override
  String get studentOffersGithubPack => 'GitHub पैक';

  @override
  String get studentOffersHowToAvail => 'लाभ कैसे लें';

  @override
  String get studentOffersEligibilityTitle => '1. पात्रता आवश्यकताएँ';

  @override
  String get studentOffersStepsTitle => '2. लाभ लेने के चरण';

  @override
  String get studentOffersOfficialLink => 'आधिकारिक ऑफ़र लिंक खोलें';

  @override
  String get studentOffersOpenOffer => 'ऑफ़र खोलें';

  @override
  String get studentOffersEligibilityGithub =>
      '13 वर्ष या अधिक आयु के सक्रिय छात्र, जिनकी GitHub Education पर मान्य स्कूल/कॉलेज ईमेल, छात्र पहचान-पत्र या नामांकन पत्र से पुष्टि हुई हो।';

  @override
  String get studentOffersEligibilityJio =>
      'भारत में पात्र प्रीपेड/पोस्टपेड प्लान वाला योग्य Jio 5G ग्राहक (बैनर पात्रता MyJio ऐप में देखें)।';

  @override
  String get studentOffersEligibilityInternshala =>
      'सक्रिय Internshala खाते और मान्य कॉलेज पहचान-पत्र/छात्र ईमेल वाला सत्यापित भारतीय कॉलेज छात्र।';

  @override
  String get studentOffersEligibilityIndia =>
      'भारत का निवासी या मान्यता प्राप्त भारतीय विश्वविद्यालय/कॉलेज का छात्र। कॉलेज पहचान-पत्र या .edu/.ac.in ईमेल तैयार रखें।';

  @override
  String get studentOffersEligibilitySheerId =>
      'कॉलेज का नाम, ईमेल या नामांकन प्रमाण देकर SheerID से सत्यापित नामांकित छात्र।';

  @override
  String studentOffersEligibilityLocation(String location) {
    return '$location में रहने वाले पात्र छात्र, जिनके पास मान्य स्कूल/विश्वविद्यालय ईमेल या छात्र पहचान-पत्र हो।';
  }

  @override
  String get studentOffersEligibilityGeneral =>
      'मान्य .edu/संस्थागत ईमेल या स्वीकृत छात्र सत्यापन (कॉलेज पहचान-पत्र/नामांकन पत्र) वाला नामांकित छात्र।';

  @override
  String get studentOffersGithubStep =>
      'GitHub Education में साइन इन करके पुष्टि करें कि आपका GitHub Student Developer Pack सक्रिय है।';

  @override
  String studentOffersOpenLinkStep(String name) {
    return '$name का छात्र ऑफ़र पेज खोलने के लिए नीचे “आधिकारिक ऑफ़र लिंक खोलें” पर टैप करें।';
  }

  @override
  String studentOffersJioStep(String name) {
    return 'MyJio ऐप में अपने Jio नंबर से लॉग इन करें और $name का लाभ बैनर खोजें।';
  }

  @override
  String get studentOffersCreateAccountStep =>
      'अपने संस्थागत (.edu/कॉलेज) ईमेल से खाता बनाएँ या साइन इन करें।';

  @override
  String studentOffersGithubUnlockStep(String name, String benefit) {
    return '$name पर अपना GitHub खाता अधिकृत करके यह लाभ अपने-आप पाएँ: $benefit।';
  }

  @override
  String get studentOffersVerifyStep =>
      'माँगे जाने पर छात्र सत्यापन पूरा करें (ईमेल OTP, SheerID या छात्र पहचान-पत्र अपलोड)।';

  @override
  String get studentOffersConfirmBenefitStep =>
      'भुगतान विधि जोड़ने से पहले बिलिंग/खाता पृष्ठ पर छूट या क्रेडिट दिखना सुनिश्चित करें।';

  @override
  String get studentOffersRenewalTip =>
      'नवीनीकरण और ऑटोपे नियम देखें: प्रचार अवधि समाप्त होने से पहले कैलेंडर रिमाइंडर रखें ताकि पूरी कीमत अपने-आप न कटे।';

  @override
  String studentOffersRegionTip(String location) {
    return 'यह लाभ केवल कुछ क्षेत्रों में है ($location)। दूसरे देश या VPN से देखने पर उपलब्धता और कीमत बदल सकती है।';
  }

  @override
  String get studentOffersGeneralTip =>
      'कॉलेज डोमेन अपने-आप पहचाना न जाए तो छात्र पहचान-पत्र की PDF/फ़ोटो तैयार रखें। ऑफ़र बिना सूचना बदल सकते हैं।';

  @override
  String cardOffersSavedCardPoints(String name, int points) {
    return '$name • $points पॉइंट्स';
  }

  @override
  String get cardOffersEligibilityTitle => '1. पात्रता और सीमाएँ';

  @override
  String get cardOffersRedemptionSteps => '2. रिडेम्पशन के चरण';

  @override
  String get cardOffersSearchOfficialBankPage =>
      'बैंक का आधिकारिक ऑफ़र पेज खोजें';

  @override
  String cardOffersOpenOfficialSource(String title) {
    return 'आधिकारिक लिंक खोलें ($title)';
  }

  @override
  String get importBankStatementTitle => 'बैंक स्टेटमेंट आयात करें';

  @override
  String get importBankStatementDescription =>
      '.pdf, .xlsx, .xls या .csv बैंक / UPI स्टेटमेंट चुनें।';

  @override
  String get importUploaded => 'अपलोड हो गया';

  @override
  String get importDefaultStatementFilename => 'स्टेटमेंट';

  @override
  String get importReleaseOrTap => 'अपलोड करने के लिए छोड़ें या टैप करें';

  @override
  String get importDropOrBrowse =>
      'फ़ाइल छोड़ें या ब्राउज़ करने के लिए टैप करें (.pdf, .xlsx, .csv)';

  @override
  String get importCancel => 'रद्द करें';

  @override
  String get safeKeepingTitle => 'सुरक्षित रखने के लिए दिया/लिया';

  @override
  String get safeKeepingSubtitle =>
      'किसी के पास केवल सुरक्षित रखने के लिए दी या ली गई राशि। यह खर्च और उधार से अलग रहती है।';

  @override
  String get safeKeepingSaved => 'सुरक्षित रखने की प्रविष्टि सहेजी गई।';

  @override
  String get safeKeepingDeleted => 'प्रविष्टि ट्रैश में भेजी गई।';

  @override
  String get safeKeepingUndo => 'वापस लें';

  @override
  String get safeKeepingHistoryTitle => 'इतिहास';

  @override
  String get safeKeepingGivenOpenBalance => 'रखने के लिए दिया · वापस नहीं आया';

  @override
  String get safeKeepingTakenOpenBalance => 'रखने के लिए लिया · वापस नहीं दिया';

  @override
  String get safeKeepingNoEntries =>
      'अभी कोई सुरक्षित रखने की प्रविष्टि नहीं है।';

  @override
  String get safeKeepingAddEntry => 'प्रविष्टि जोड़ें';

  @override
  String get safeKeepingType => 'दिशा';

  @override
  String get safeKeepingGiven => 'रखने के लिए दिया';

  @override
  String get safeKeepingTaken => 'रखने के लिए लिया';

  @override
  String get safeKeepingPerson => 'व्यक्ति';

  @override
  String get safeKeepingNameRequired => 'व्यक्ति का नाम दर्ज करें।';

  @override
  String get safeKeepingAmount => 'राशि';

  @override
  String get safeKeepingAmountInvalid => 'शून्य से अधिक राशि दर्ज करें।';

  @override
  String get safeKeepingNotes => 'नोट (वैकल्पिक)';

  @override
  String get safeKeepingSave => 'प्रविष्टि सहेजें';

  @override
  String get safeKeepingReturned => 'वापस किया';

  @override
  String get safeKeepingOpen => 'अभी सुरक्षित रखी है';

  @override
  String get safeKeepingActions => 'प्रविष्टि के विकल्प';

  @override
  String get safeKeepingMarkReturned => 'वापस किया चिह्नित करें';

  @override
  String get safeKeepingDelete => 'मिटाएँ';

  @override
  String get gstToolsTitle => 'GST और बिल';

  @override
  String get gstToolsSubtitle =>
      'GSTIN का प्रारूप जाँचें, करदाता नियम समझें, बिल स्कैन करें और कॉइन देखें।';

  @override
  String get gstCheckerTitle => 'GST करदाता जागरूकता';

  @override
  String get gstinInputLabel => 'GSTIN (15 अक्षर)';

  @override
  String get gstinValidateButton => 'GSTIN जाँचें';

  @override
  String get gstinIssueLength => 'GSTIN में ठीक 15 अक्षर होने चाहिए।';

  @override
  String get gstinIssueFormat => 'GSTIN का अक्षर प्रारूप सही नहीं है।';

  @override
  String get gstinIssueState => 'GSTIN का राज्य कोड पहचाना नहीं गया।';

  @override
  String get gstinIssuePan => 'GSTIN में PAN का भाग अमान्य है।';

  @override
  String get gstinIssueEntity => 'GSTIN का इकाई कोड अमान्य है।';

  @override
  String get gstinIssueMarker => 'GSTIN का पंजीकरण चिह्न अमान्य है।';

  @override
  String get gstinIssueCheckDigit => 'GSTIN का जाँच अंक मेल नहीं खाता।';

  @override
  String get gstinFormatValid => 'प्रारूप और जाँच अंक सही हैं';

  @override
  String gstinStateCodeDetails(String code, String state) {
    return 'राज्य कोड $code: $state। यह केवल प्रारूप जाँच है—पंजीकरण की स्थिति प्रमाणित नहीं होती।';
  }

  @override
  String get gstinNoRegistrationLookup =>
      'सही प्रारूप से यह पुष्टि नहीं होती कि GST पंजीकरण सक्रिय है।';

  @override
  String get gstTaxpayerTypeLabel =>
      'करदाता प्रकार (GST प्रमाणपत्र से पुष्टि करें)';

  @override
  String get gstTypeUnknown => 'प्रमाणपत्र से चुनें';

  @override
  String get gstTypeRegular => 'नियमित';

  @override
  String get gstTypeComposition => 'कंपोज़िशन';

  @override
  String get gstTypeOther => 'अन्य / आकस्मिक / छूट';

  @override
  String get gstTypeUnknownGuidance =>
      'GST प्रमाणपत्र पर दिखा पंजीकरण प्रकार चुनें। इंटरनेट न हो या संदेह हो तो आधिकारिक पोर्टल पर जाँचें; केवल GSTIN प्रारूप से स्थिति न मानें।';

  @override
  String get gstTypeRegularGuidance =>
      'नियमित करदाता सामान्यतः करयोग्य आपूर्ति पर GST लेते हैं और टैक्स इनवॉइस देते हैं; छूट, सीमा और अन्य शर्तें लागू होती हैं। रिवर्स चार्ज (RCM) में कर की जिम्मेदारी प्राप्तकर्ता पर हो सकती है।';

  @override
  String get gstTypeCompositionGuidance =>
      'पात्र कंपोज़िशन करदाता योजना के अनुसार लेवी देते हैं; सामान्यतः GST अलग से नहीं वसूल सकते, बिल ऑफ सप्लाई देते हैं और इनपुट टैक्स क्रेडिट नहीं ले सकते। मौजूदा नियमों में पात्रता और अपवाद जाँचें।';

  @override
  String get gstTypeOtherGuidance =>
      'आकस्मिक करयोग्य व्यक्तियों को पंजीकरण और कर देना पड़ सकता है; छूट वाली आपूर्ति और अन्य प्रकारों के नियम अलग हैं। RCM में प्राप्तकर्ता जिम्मेदार हो सकता है—“अन्य” का अर्थ हमेशा छूट या शून्य कर नहीं है।';

  @override
  String get gstManualSelectionTitle => 'ऑफ़लाइन या मैन्युअल जाँच';

  @override
  String get gstTaxCollectionTitle => 'कर वसूली और दस्तावेज़ मार्गदर्शन';

  @override
  String get gstOnlineLookupTitle => 'आधिकारिक स्थिति जाँच';

  @override
  String get gstOnlineLookupBody =>
      'आधिकारिक खोज के लिए इंटरनेट या CAPTCHA की जरूरत हो सकती है। उपलब्ध न होने पर GST प्रमाणपत्र देखें और ऊपर सही करदाता प्रकार चुनें।';

  @override
  String get gstOpenOfficialSearch => 'आधिकारिक करदाता खोज खोलें';

  @override
  String get gstReferencesTitle => 'आधिकारिक संदर्भ और नियम';

  @override
  String get gstReferenceSearchTitle => 'GST पोर्टल: करदाता खोजें';

  @override
  String get gstReferenceSearchBody =>
      'आधिकारिक GST पोर्टल पर सार्वजनिक पंजीकरण विवरण देखें; उपलब्धता और CAPTCHA बदल सकते हैं।';

  @override
  String get gstReferenceRulesTitle => 'CBIC: GST अधिनियम, नियम और अधिसूचनाएँ';

  @override
  String get gstReferenceRulesBody =>
      'टैक्स इनवॉइस, बिल ऑफ सप्लाई, कंपोज़िशन, छूट और रिवर्स-चार्ज नियमों की पुष्टि वर्तमान CBIC सामग्री से करें।';

  @override
  String get gstReferenceUpdatesTitle => 'GST पोर्टल: समाचार और अपडेट';

  @override
  String get gstReferenceUpdatesBody =>
      'बदलावों के लिए आधिकारिक घोषणाएँ देखें; यह ऐप लाइव करदाता स्थिति प्राप्त या प्रमाणित नहीं करता।';

  @override
  String get gstDisclaimer =>
      'केवल जागरूकता के लिए—यह कानूनी या कर सलाह नहीं है। GST का उपचार पंजीकरण, आपूर्ति, स्थान, सीमाओं, छूट और वर्तमान नियमों पर निर्भर करता है; योग्य विशेषज्ञ या संबंधित प्राधिकरण से सलाह लें।';

  @override
  String get gstScanBillAction => 'बिल स्कैन करें';

  @override
  String get gstOpenCoinsAction => 'कॉइन वॉलेट';

  @override
  String get gstLinkUnavailable => 'संदर्भ लिंक नहीं खुल सका।';

  @override
  String get billScanChooseSource => 'बिल जोड़ने का तरीका चुनें';

  @override
  String get billScanCamera => 'फ़ोटो लें';

  @override
  String get billScanGallery => 'फ़ोटो से चुनें';

  @override
  String get billScanFiles => 'रसीद की तस्वीर या PDF चुनें';

  @override
  String get billScanGstinLabel => 'GSTIN (वैकल्पिक)';

  @override
  String get billScanInvoiceNumberLabel => 'इनवॉइस / बिल नंबर (वैकल्पिक)';

  @override
  String get coinsWalletDuplicateBillTag => 'डुप्लिकेट बिल';

  @override
  String get coinsWalletZeroCoins => '0 कॉइन';

  @override
  String get editProfilePhotoLabel => 'फ़ोटो बदलें';

  @override
  String get changeProfilePhoto => 'प्रोफ़ाइल फ़ोटो चुनें';

  @override
  String get removeProfilePhoto => 'फ़ोटो हटाएँ';

  @override
  String get profilePhotoUpdated => 'प्रोफ़ाइल फ़ोटो अपडेट हो गई।';

  @override
  String get profilePhotoRemoved => 'प्रोफ़ाइल फ़ोटो हटा दी गई।';

  @override
  String get profilePhotoTooLarge => 'कृपया 2 MB से छोटी तस्वीर चुनें।';

  @override
  String get profilePhotoPickFailed => 'चयनित फ़ोटो लोड नहीं हो सकी।';

  @override
  String indicatorWarmingUp(int count) {
    return 'डेटा तैयार हो रहा है ($count बार)';
  }

  @override
  String indicatorNeedBars(int requiredCount) {
    return 'कम से कम $requiredCount बार ज़रूरी';
  }

  @override
  String get safeKeepingUpdated => 'अमानत प्रविष्टि अपडेट हो गई।';

  @override
  String get safeKeepingEditEntry => 'प्रविष्टि संपादित करें';

  @override
  String get safeKeepingReopenEntry => 'खुला चिह्नित करें';

  @override
  String get dateLabel => 'तारीख';

  @override
  String get deleteLabel => 'हटाएँ';

  @override
  String get principalAmountShort => 'मूलधन';

  @override
  String get interestRateShort => 'ब्याज दर';

  @override
  String get finalAmountShort => 'अंतिम राशि';

  @override
  String get zeroPercentSafekeeping => '0% (अमानत)';

  @override
  String get zeroPercentNoInterest => '0% (बिना ब्याज)';

  @override
  String get lendingAddEntryTitle => 'उधार देना / लेना जोड़ें';

  @override
  String get lendingEditEntryTitle => 'उधार प्रविष्टि संपादित करें';

  @override
  String get startDateLabel => 'शुरुआती तारीख';

  @override
  String get optionalDueDateLabel => 'वैकल्पिक देय तारीख';

  @override
  String get dueDateShortLabel => 'देय';

  @override
  String get remindBeforeDueDateLabel => 'देय तारीख से पहले याद दिलाएँ:';

  @override
  String lendingReminderDaysChip(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिन',
      one: '1 दिन',
    );
    return '$_temp0';
  }

  @override
  String get simpleShort => 'साधारण';

  @override
  String get compoundShort => 'चक्रवृद्धि';

  @override
  String get lentShort => 'दिया गया';

  @override
  String get borrowedShort => 'लिया गया';

  @override
  String get borrowedLoansShort => 'लिया गया / ऋण';

  @override
  String get settledLabel => 'निपटान हुआ';

  @override
  String lendingRemindBeforeDays(int days) {
    return '$days दिन पहले याद दिलाएँ';
  }

  @override
  String get reopenLabel => 'फिर से खोलें';

  @override
  String get markSettledLabel => 'निपटान चिह्नित करें';

  @override
  String get individualsTitle => 'व्यक्तिगत खाते';

  @override
  String get individualsSubtitle =>
      'उधार, कर्ज और अमानत का प्रति-व्यक्ति शुद्ध शेष';

  @override
  String get individualsSearchHint => 'व्यक्ति के नाम से खोजें...';

  @override
  String get individualsEmptyTitle => 'अभी कोई व्यक्तिगत शेष नहीं है';

  @override
  String get individualsEmptySubtitle =>
      'हर व्यक्ति का शुद्ध हिसाब देखने के लिए उधार या अमानत प्रविष्टियाँ जोड़ें।';

  @override
  String individualsEntrySummary(int lendingCount, int safekeepingCount) {
    return '$lendingCount उधार · $safekeepingCount अमानत';
  }

  @override
  String get toReceiveLabel => 'प्राप्त करना है';

  @override
  String get toPayLabel => 'देना है';

  @override
  String get netPositionLabel => 'शुद्ध स्थिति';

  @override
  String get obligationsCommitmentsTitle => 'उधार, ऋण और अमानत';

  @override
  String get householdEditGroupDialogTitle => 'समूह संपादित करें';

  @override
  String get householdGroupCreated => 'समूह बन गया।';

  @override
  String get householdGroupUpdated => 'समूह अपडेट हो गया।';

  @override
  String get householdDeleteGroupTitle => 'समूह हटाएँ';

  @override
  String householdDeleteGroupConfirm(String name) {
    return 'क्या \"$name\" और उसके सभी बंटवारा शेष हटाएँ? आप तुरंत पूर्ववत कर सकते हैं।';
  }

  @override
  String householdGroupDeleted(String name) {
    return '\"$name\" हटाया गया।';
  }

  @override
  String get gstConstitutionIndividual => 'व्यक्तिगत / प्रोप्राइटरशिप';

  @override
  String get gstConstitutionCompany => 'कंपनी (प्रा. लि. / पब्लिक लि.)';

  @override
  String get gstConstitutionHuf => 'हिंदू अविभाजित परिवार (HUF)';

  @override
  String get gstConstitutionPartnership => 'पार्टनरशिप फर्म / LLP';

  @override
  String get gstConstitutionAop => 'व्यक्तियों का संघ (AOP)';

  @override
  String get gstConstitutionTrust => 'ट्रस्ट';

  @override
  String get gstConstitutionBoi => 'व्यक्तियों का निकाय (BOI)';

  @override
  String get gstConstitutionLocalAuthority => 'स्थानीय प्राधिकरण';

  @override
  String get gstConstitutionArtificialJuridical => 'कृत्रिम विधिक व्यक्ति';

  @override
  String get gstConstitutionGovernment => 'सरकारी विभाग / PSU';

  @override
  String get gstConstitutionOther => 'अन्य पंजीकृत इकाई';

  @override
  String get gstAutoDerivedTitle => 'स्वतः करदाता वर्गीकरण और नियम';

  @override
  String get gstAutoDerivedDefaultBody =>
      'राज्य क्षेत्राधिकार, एम्बेडेड PAN, व्यवसाय संविधान और पंजीकरण क्रम स्वतः प्राप्त करने के लिए ऊपर 15-अंकीय GSTIN दर्ज करें। नियमित बनाम कंपोज़िशन योजना की स्थिति आधिकारिक GSTN रजिस्ट्री में होती है (इनवॉइस शीर्षक से जाँचें: Tax Invoice = नियमित; Bill of Supply = कंपोज़िशन)।';

  @override
  String gstAutoDerivedValidBody(String pan, int regCount, String stateName) {
    return 'GSTIN से स्वतः प्राप्त: PAN $pan · $stateName में पंजीकरण #$regCount। नोट: GSTIN संरचना इकाई का प्रकार और राज्य दर्शाती है; लाइव योजना (नियमित/कंपोज़िशन) और सक्रिय स्थिति GSTN या विक्रेता के बिल से जाँचें।';
  }

  @override
  String get gstFieldGstin => 'GSTIN';

  @override
  String get gstFieldLegalName => 'कानूनी नाम';

  @override
  String get gstFieldTradeName => 'व्यापारिक नाम';

  @override
  String get gstFieldRegistrationDate => 'पंजीकरण / प्रभावी तिथि';

  @override
  String get gstFieldConstitution => 'व्यवसाय का संविधान';

  @override
  String get gstFieldGstinStatus => 'GSTIN स्थिति';

  @override
  String get gstFieldTaxpayerType => 'करदाता प्रकार';

  @override
  String get gstFieldJurisdictionState => 'क्षेत्राधिकार / राज्य';

  @override
  String get gstFieldPrincipalPlace => 'मुख्य व्यवसाय स्थल';

  @override
  String get gstFieldAadhaarKyc => 'आधार / ई-KYC स्थिति';

  @override
  String get gstFieldCoreActivity => 'मुख्य गतिविधि';

  @override
  String get gstFieldPanAndRegCount => 'PAN और पंजीकरण संख्या';

  @override
  String get gstPendingInput => 'ऊपर 15-अंकीय GSTIN दर्ज करें';

  @override
  String get gstPendingValidGstin => 'मान्य GSTIN की प्रतीक्षा';

  @override
  String get gstLivePortalRequiredNote =>
      'आधिकारिक GSTN जाँच आवश्यक (CAPTCHA आधारित)';

  @override
  String get gstStatusNotChecked => 'अभी जाँच नहीं हुई';

  @override
  String get gstStatusChecksumValid =>
      'प्रारूप और Mod-36 चेकसम मान्य (लाइव स्थिति GSTN पर जाँचें)';

  @override
  String get gstTaxpayerAutoClassificationValue =>
      'नियमित / कंपोज़िशन (Tax Invoice बनाम Bill of Supply या GSTN से पुष्टि करें)';

  @override
  String get gstTaxpayerDefaultClassificationValue =>
      'नियमित / कंपोज़िशन / कैज़ुअल / SEZ (GSTN या बिल से पुष्टि)';

  @override
  String gstPrincipalPlaceDerived(String stateName) {
    return 'राज्य: $stateName (पूरा पता आधिकारिक GSTN पर)';
  }

  @override
  String get gstTrySampleLabel => 'उदाहरण आज़माएँ';

  @override
  String get gstSummaryTableTitle => 'GST करदाता सारांश तालिका';

  @override
  String get gstInAppDocsTitle => 'इन-ऐप GST संदर्भ मार्गदर्शिका';

  @override
  String get gstDocAnatomyTitle => '15-अंकीय GSTIN संरचना और चेकसम';

  @override
  String get gstDocAnatomySubtitle =>
      'राज्य कोड, PAN इकाई अक्षर, पंजीकरण क्रम और Mod-36 जाँच अंक समझें।';

  @override
  String get gstDocAnatomySec1Heading => '15-अंकीय GSTIN की संरचना';

  @override
  String get gstDocAnatomySec1Body =>
      '• अंक 1–2: राज्य/केंद्रशासित प्रदेश कोड (जैसे 27 = महाराष्ट्र, 29 = कर्नाटक, 07 = दिल्ली)।\n• अक्षर 3–12: व्यवसाय या स्वामी का 10-अंकीय PAN।\n• अक्षर 13: उस राज्य में पंजीकरण संख्या (1–9, फिर A–Z)।\n• अक्षर 14: डिफ़ॉल्ट \'Z\'।\n• अक्षर 15: पहले 14 अक्षरों से गणना किया गया Mod-36 चेकसम।';

  @override
  String get gstDocAnatomySec2Heading =>
      'PAN के चौथे अक्षर से व्यवसाय का प्रकार';

  @override
  String get gstDocAnatomySec2Body =>
      'P = व्यक्तिगत/प्रोप्राइटर · C = कंपनी · F = पार्टनरशिप/LLP · H = HUF · A = AOP · T = ट्रस्ट · B = BOI · L = स्थानीय प्राधिकरण · G = सरकार · J = कृत्रिम विधिक व्यक्ति।';

  @override
  String get gstDocSchemesTitle => 'नियमित बनाम कंपोज़िशन करदाता नियम';

  @override
  String get gstDocSchemesSubtitle =>
      'Tax Invoice बनाम Bill of Supply, इनपुट टैक्स क्रेडिट और कर वसूली नियमों की तुलना।';

  @override
  String get gstDocInvoiceChecklistTitle =>
      'उपभोक्ता बिल और कर सत्यापन जाँच सूची';

  @override
  String get gstDocInvoiceChecklistSubtitle =>
      'CGST + SGST बनाम IGST, इनवॉइस क्रमांक और कंपोज़िशन बिलिंग त्रुटियाँ पहचानें।';

  @override
  String get gstDocChecklistSec1Heading =>
      'मान्य नियमित GST Tax Invoice में क्या होना चाहिए';

  @override
  String get gstDocChecklistSec1Body =>
      '• शीर्षक स्पष्ट रूप से \'Tax Invoice\' हो।\n• विक्रेता का 15-अंकीय GSTIN, कानूनी/व्यापारिक नाम और क्रमबद्ध इनवॉइस संख्या।\n• कर योग्य मूल्य और CGST + SGST (राज्य के भीतर) या IGST (अंतर-राज्य) का विवरण।\n• लागू होने पर HSN (वस्तु) या SAC (सेवा) कोड।';

  @override
  String get gstDocChecklistSec2Heading => 'कंपोज़िशन डीलर चेतावनी संकेत';

  @override
  String get gstDocChecklistSec2Body =>
      '• कंपोज़िशन करदाता को \'Tax Invoice\' नहीं बल्कि \'Bill of Supply\' जारी करना अनिवार्य है।\n• बिल पर लिखा होना चाहिए: \'Composition taxable person, not eligible to collect tax on supplies\'।\n• वे ग्राहक से बिल के ऊपर अलग से GST प्रतिशत नहीं वसूल सकते।';

  @override
  String get gstOptionalPortalNote =>
      'वैकल्पिक बाहरी जाँच: यह केवल तब आवश्यक है जब आपको आधिकारिक CAPTCHA-सुरक्षित GST पोर्टल से लाइव GSTN विवरण (कानूनी नाम, व्यापारिक नाम, पंजीकरण तिथि, सक्रिय स्थिति, पता, ई-KYC, मुख्य गतिविधि) चाहिए।';

  @override
  String get gstScanBillHeadline => 'GSTIN ऑटो-भरने के लिए बिल स्कैन करें';

  @override
  String get gstScanBillPrimaryHint =>
      'रसीद या PDF से 15-अंकीय GSTIN पहचानें और तुरंत GST जाँच चलाएं।';

  @override
  String get gstTradeNameInputLabel => 'व्यापार / विक्रेता नाम (वैकल्पिक)';

  @override
  String get gstTradeNameInputHint =>
      'स्कैन किए गए बिल से ऑटो-भरा या स्वयं लिखें';

  @override
  String gstScannedBillSummary(String merchant, String gstin) {
    return 'स्कैन किया गया बिल: $merchant · GSTIN $gstin';
  }

  @override
  String gstScannedBillNoGstin(String merchant) {
    return 'बिल स्कैन हुआ ($merchant), पर कोई मान्य 15-अंकीय GSTIN नहीं मिला। जाँचने के लिए नीचे दर्ज करें।';
  }

  @override
  String get gstFieldInvoiceNumber => 'इनवॉइस / बिल संख्या';

  @override
  String gstFromScannedBillTag(String value) {
    return '$value (स्कैन किए गए बिल से)';
  }

  @override
  String gstUserEnteredTag(String value) {
    return '$value (आपके द्वारा दर्ज)';
  }

  @override
  String get overviewLoadError => 'आपका वित्तीय डेटा लोड नहीं हो सका।';

  @override
  String lendingLogRepaymentTitle(String name) {
    return 'भुगतान दर्ज करें • $name';
  }

  @override
  String lendingRemainingBalanceLabel(String amount) {
    return 'शेष राशि: $amount';
  }

  @override
  String get billAttachedTitle => 'संलग्न बिल';

  @override
  String get billClosePreviewTooltip => 'पूर्वावलोकन बंद करें';

  @override
  String billPdfSavedSize(String size) {
    return 'PDF बिल सुरक्षित रूप से सहेजा गया ($size KB)।';
  }

  @override
  String get billPdfAttached => 'इस लेनदेन से PDF बिल संलग्न है।';

  @override
  String get billImageUnavailable => 'बिल छवि पूर्वावलोकन उपलब्ध नहीं है।';

  @override
  String get billEnterMerchantOrTitle => 'कृपया व्यापारी या शीर्षक दर्ज करें।';

  @override
  String get billEnterValidTotal => 'मान्य कुल राशि (₹) दर्ज करें।';

  @override
  String billSaveFailed(String error) {
    return 'बिल सहेजा नहीं जा सका: $error';
  }

  @override
  String get exportAnalysisReport => 'विश्लेषण रिपोर्ट';

  @override
  String get exportCompleteExport => 'पूर्ण निर्यात';

  @override
  String get exportDateRange => 'दिनांक सीमा';

  @override
  String get exportChangeLabel => 'बदलें';

  @override
  String exportFailedError(String error) {
    return 'निर्यात विफल: $error';
  }

  @override
  String get splitAddLine => 'पंक्ति जोड़ें';

  @override
  String get splitSaveSplits => 'विभाजन सहेजें';

  @override
  String get casPasswordTitle => 'CAS PDF पासवर्ड (वैकल्पिक)';

  @override
  String get casPasswordLabel => 'यदि एन्क्रिप्टेड है तो PDF पासवर्ड दर्ज करें';

  @override
  String get casSkipLabel => 'छोड़ें';

  @override
  String get refundModeStandardLabel => 'सामान्य';

  @override
  String get refundModeRbiLabel => 'RBI सुरक्षा';

  @override
  String get refundModeSettingsTitle => 'रिफंड ट्रैकिंग मोड';

  @override
  String get refundModeSettingsSubtitle =>
      'सामान्य ट्रैकिंग और RBI सुरक्षा (T+1/T+5 समयसीमा व ₹100/दिन अनुमान) के बीच स्विच करें';

  @override
  String get refundModeStandardSubtitle => 'सामान्य रिफंड ट्रैकिंग वर्कफ़्लो';

  @override
  String get refundModeRbiSubtitle =>
      'स्वचालित समयसीमा व विलंब मुआवज़ा (RBI/DPSS/2026-27/484)';

  @override
  String get rbiTxTypeLabel => 'लेन-देन का प्रकार (RBI समयसीमा)';

  @override
  String get rbiTxTypeNone => 'निर्दिष्ट नहीं (RBI समयसीमा छोड़ें)';

  @override
  String get rbiTxTypeUpiP2p => 'UPI P2P ट्रांसफर (T+1)';

  @override
  String get rbiTxTypeImps => 'IMPS ट्रांसफर (T+1)';

  @override
  String get rbiTxTypeCardToCard => 'कार्ड-टू-कार्ड ट्रांसफर (T+1)';

  @override
  String get rbiTxTypeUpiMerchant => 'UPI मर्चेंट भुगतान (T+5)';

  @override
  String get rbiTxTypeAtmCash => 'ATM नकद निकासी (T+5)';

  @override
  String get rbiTxTypeCardPosEcom => 'कार्ड PoS / ई-कॉमर्स (T+5)';

  @override
  String get rbiGroupT1 => 'T + 1 कैलेंडर दिन की समयसीमा';

  @override
  String get rbiGroupT5 => 'T + 5 कैलेंडर दिन की समयसीमा';

  @override
  String get rbiDueDateLabel => 'RBI देय तिथि';

  @override
  String rbiDeadlineDaysLabel(int days) {
    return 'T+$days समयसीमा';
  }

  @override
  String get rbiStatusWithinDeadline => 'समयसीमा के भीतर';

  @override
  String get rbiStatusOverdue => 'विलंबित / अतिदेय';

  @override
  String get rbiStatusRefundedOnTime => 'रिफंड हुआ • समय पर';

  @override
  String rbiStatusRefundedLate(int days) {
    return 'रिफंड हुआ • $days दिन देरी से';
  }

  @override
  String get rbiDueToday => 'आज देय';

  @override
  String get rbiDueTomorrow => 'कल देय';

  @override
  String rbiDaysLeft(int days) {
    return '$days दिन शेष';
  }

  @override
  String rbiDaysOverdueCount(int days) {
    return '$days दिन अतिदेय';
  }

  @override
  String get rbiEstCompensationLabel => 'अनुमानित RBI मुआवज़ा';

  @override
  String rbiEstCompensationValue(String amount, int days) {
    return '$amount ($days दिन × ₹100)';
  }

  @override
  String rbiDisclaimerNote(int days) {
    return 'RBI निर्देश 2026 के तहत अनुमानित (T+$days के बाद ₹100/दिन)। वास्तविक क्रेडिट बैंक पात्रता और घरेलू लेन-देन नियमों पर निर्भर करता है।';
  }

  @override
  String get rbiSummaryTitle => 'RBI सुरक्षा अवलोकन';

  @override
  String get rbiSummarySubtitle =>
      'RBI/DPSS/2026-27/484 • 24 दिसंबर 2026 से प्रभावी';

  @override
  String get rbiSummaryTotalComp => 'अनुमानित मुआवज़ा';

  @override
  String get rbiSummaryOverdue => 'अतिदेय मामले';

  @override
  String get rbiSummaryWithinDeadline => 'समयसीमा के भीतर';

  @override
  String get rbiSummaryLateSettled => 'देरी से निपटान';

  @override
  String get rbiUntaggedHint =>
      'T+1 / T+5 समयसीमा ट्रैकिंग के लिए लेन-देन का प्रकार चुनने हेतु किसी प्रविष्टि को संपादित करें।';

  @override
  String rbiUntaggedCount(int count) {
    return '$count बिना लेन-देन प्रकार के';
  }

  @override
  String get userManualTitle => 'उपयोगकर्ता पुस्तिका';

  @override
  String get userManualSubtitle =>
      'MyMoney के हर फ़ीचर की विस्तृत चरण-दर-चरण मार्गदर्शिका';

  @override
  String get userManualSearchHint => 'विषय, नियम, सूत्र या सुझाव खोजें...';

  @override
  String get userManualClearSearch => 'खोज साफ़ करें';

  @override
  String get userManualExpandAll => 'सभी खोलें';

  @override
  String get userManualCollapseAll => 'सभी बंद करें';

  @override
  String get userManualNoMatches => 'आपकी खोज से कोई अनुभाग मेल नहीं खाता।';

  @override
  String get userManualClearFilters => 'खोज और फ़िल्टर साफ़ करें';

  @override
  String get userManualFooter =>
      'MyMoney उपयोगकर्ता पुस्तिका • लोकल-फ़र्स्ट व्यक्तिगत वित्त गाइड';

  @override
  String get exportReportTypeLabel => 'रिपोर्ट प्रकार';

  @override
  String get exportReportRegularTitle => 'सामान्य रिपोर्ट';

  @override
  String get exportReportRegularSubtitle =>
      'चुनने योग्य अनुभागों के साथ मौजूदा MyMoney एक्सपोर्ट';

  @override
  String get exportReportCaTitle => 'CA रिपोर्ट';

  @override
  String get exportReportCaSubtitle =>
      'चार्टर्ड अकाउंटेंट समीक्षा हेतु अनुसूचियाँ, ट्रांसफर मिलान और ऑडिट चेकलिस्ट';

  @override
  String get exportFormatLabel => 'एक्सपोर्ट फ़ॉर्मैट';

  @override
  String get exportFormatTxt => 'टेक्स्ट (.txt)';

  @override
  String get exportSaveDestinationNote =>
      'फ़ाइल कहाँ सेव करनी है, यह आप सिस्टम सेव डायलॉग में चुनेंगे।';

  @override
  String get exportCaDisclaimerShort =>
      'नोट: यह CA समीक्षा के लिए लेज़र डेटा व्यवस्थित करता है; औपचारिक ऑडिट, टैक्स फ़ाइलिंग या CA/SEBI प्रमाणन का विकल्प नहीं है।';

  @override
  String get exportCaSchedulesTitle => 'शामिल CA अनुसूचियाँ';

  @override
  String get exportCaSchedulesList =>
      'कार्यकारी सारांश • नकद/कार्ड/UPI शेष • श्रेणीबद्ध लेज़र • ट्रांसफर मिलान • GSTIN और बिल स्कैन • रिफ़ंड व RBI स्थिति • उधार, सुरक्षित राशि और ऑटोपे • ऑडिट चेकलिस्ट';

  @override
  String get themeLiquidGlassTitle => 'लिक्विड ग्लास / पारभासी';

  @override
  String get themeLiquidGlassSubtitle =>
      'हल्का फ़्रॉस्टेड ब्लर, महीन बॉर्डर और स्पष्ट कंट्रास्ट (स्मूथ फ़ॉलबैक सहित)';

  @override
  String get authSignInWithPasskey => 'पासकी से साइन इन करें';

  @override
  String get updateAvailableTitle => 'नया अपडेट उपलब्ध है';

  @override
  String updateAvailableMessage(String latestVersion, String currentVersion) {
    return 'MyMoney का नया संस्करण ($latestVersion) उपलब्ध है। आप वर्तमान में $currentVersion का उपयोग कर रहे हैं। क्या आप अभी अपडेट करना चाहते हैं?';
  }

  @override
  String updateBannerSubtitle(String latestVersion) {
    return 'संस्करण $latestVersion GitHub Releases पर उपलब्ध है।';
  }

  @override
  String get updateNow => 'अभी अपडेट करें';

  @override
  String get updateLater => 'बाद में';

  @override
  String get updateDontShowAgain => 'फिर से न दिखाएँ';

  @override
  String get termsQuickJumpLabel => 'अनुभाग पर जाएँ';

  @override
  String get termsAcceptanceFooter =>
      'MyMoney का निरंतर उपयोग करके आप पुष्टि करते हैं कि आपने इन नियम एवं शर्तों को पढ़कर समझ लिया है और मानते हैं कि MyMoney एक व्यक्तिगत ट्रैकिंग टूल है, कोई विनियमित वित्तीय संस्थान नहीं।';

  @override
  String get termsSection8Title => '8. स्वीकार्य उपयोग और प्रतिबंधित दुरुपयोग';

  @override
  String get termsSection8Body =>
      'ऐप का उपयोग केवल वैध व्यक्तिगत या अधिकृत घरेलू रिकॉर्ड-कीपिंग के लिए करें। रिवर्स इंजीनियरिंग, अनधिकृत डेटा अपलोड या सुरक्षा बायपास सख्त वर्जित है।';

  @override
  String get termsSection9Title => '9. बौद्धिक संपदा एवं लाइसेंस';

  @override
  String get termsSection9Body =>
      'MyMoney ब्रांड, लोगो, डिज़ाइन और कोड संबंधित बौद्धिक संपदा कानूनों द्वारा सुरक्षित हैं। आपके द्वारा दर्ज वित्तीय डेटा आपका ही रहता है।';

  @override
  String get termsSection10Title => '10. अस्वीकरण एवं दायित्व की सीमा';

  @override
  String get termsSection10Body =>
      'MyMoney \'जैसा है\' प्रदान किया जाता है। लागू कानून की अधिकतम सीमा तक MyMoney और इसके डेवलपर्स किसी भी प्रत्यक्ष या अप्रत्यक्ष वित्तीय हानि या डेटा हानि के लिए उत्तरदायी नहीं होंगे।';

  @override
  String get termsSection11Title => '11. क्षतिपूर्ति, निलंबन एवं समाप्ति';

  @override
  String get termsSection11Body =>
      'दुरुपयोग या शर्तों के उल्लंघन से उत्पन्न किसी भी दावे के लिए आप MyMoney को क्षतिपूर्ति करने के लिए सहमत हैं। आप कभी भी ऐप का उपयोग बंद कर डेटा हटा सकते हैं।';

  @override
  String get termsSection12Title =>
      '12. लागू कानून, क्षेत्राधिकार (भारत) और अपडेट';

  @override
  String get termsSection12Body =>
      'ये शर्तें भारत के कानूनों द्वारा शासित हैं और विवाद भारत के सक्षम न्यायालयों के अधीन होंगे। शर्तें समय-समय पर अपडेट की जा सकती हैं।';

  @override
  String get fontScaleTitle => 'फ़ॉन्ट आकार';

  @override
  String get fontScaleSubtitle =>
      'पूरे ऐप में टेक्स्ट का आकार अपनी सुविधा अनुसार बदलें।';

  @override
  String get fontScaleCompact => 'छोटा';

  @override
  String get fontScaleNormal => 'डिफ़ॉल्ट';

  @override
  String get fontScaleLarge => 'बड़ा';

  @override
  String get fontScaleExtraLarge => 'अतिरिक्त बड़ा';

  @override
  String get fontScalePreviewText =>
      'नमूना बैलेंस: ₹48,250 · नकद + कार्ड + UPI';

  @override
  String get launcherViewToggleTitle => 'लॉन्चर व्यू';

  @override
  String get launcherViewToggleSubtitle =>
      'डिफ़ॉल्ट होम व्यू: साफ श्रेणी टाइलें और त्वरित खोज (नॉर्मल व्यू के लिए बंद करें)।';

  @override
  String get launcherViewTitle => 'लॉन्चर व्यू';

  @override
  String get launcherViewSubtitle =>
      'किसी भी MyMoney सुविधा, टूल या सेटिंग पर सीधे जाएँ।';

  @override
  String get launcherSwitchToNormalView => 'नॉर्मल व्यू';

  @override
  String get launcherSearchHint => 'सुविधाएँ, टूल, रिपोर्ट, सेटिंग्स खोजें…';

  @override
  String get launcherNoResults => 'कोई मिलान करने वाली सुविधा नहीं मिली।';

  @override
  String get launcherCategoryAll => 'सभी';

  @override
  String get launcherCategoryCore => 'मुख्य और लेजर';

  @override
  String get launcherCategoryPlanning => 'योजना और विश्लेषण';

  @override
  String get launcherCategoryInvestments => 'निवेश और बाज़ार';

  @override
  String get launcherCategoryImportExport => 'आयात';

  @override
  String get launcherCategoryUtilities => 'उपयोगिताएँ और सिंक';

  @override
  String get launcherCategorySettings => 'सेटिंग्स और सहायता';

  @override
  String get launcherItemOverviewSub => 'डैशबोर्ड सारांश और बैलेंस';

  @override
  String get launcherItemTransactionsSub => 'पूरा लेजर और फ़िल्टर';

  @override
  String get launcherItemAnalysisSub => 'चार्ट और खर्च विश्लेषण';

  @override
  String get launcherItemInvestmentsSub => 'होल्डिंग्स, खरीद और बिक्री';

  @override
  String get launcherItemNewsSub => 'बाज़ार समाचार';

  @override
  String get launcherItemThemeSub => 'डार्क मोड, फ़ॉन्ट आकार और ग्लास';

  @override
  String get launcherItemMoreSub => 'पूरा मेनू, मैनुअल और प्रोफ़ाइल';

  @override
  String get launcherItemTermsSub => 'कानूनी शर्तें और अस्वीकरण';

  @override
  String get widgetQuickExpenseLabel => 'त्वरित खर्च';

  @override
  String get widgetQuickIncomeLabel => 'त्वरित आय';

  @override
  String get widgetQuickTransferLabel => 'त्वरित ट्रांसफ़र';

  @override
  String get widgetQuickCalculatorLabel => 'कैलकुलेटर';

  @override
  String get widgetBudgetStatusLabel => 'बजट स्थिति';

  @override
  String get studentOffersGroupTravel => 'यात्रा और रेलवे';

  @override
  String get studentOffersGroupTech => 'टेक और डेवलपर';

  @override
  String get studentOffersGroupProductivity => 'प्रोडक्टिविटी और लर्निंग';

  @override
  String get studentOffersGroupLifestyle => 'लाइफस्टाइल और शॉपिंग';

  @override
  String get studentOffersGroupFoodEntertainment => 'फूड और मनोरंजन';

  @override
  String get studentOffersVerifyAll => 'सभी सत्यापन';

  @override
  String get studentOffersVerifyIdCard => 'कॉलेज ID कार्ड';

  @override
  String get studentOffersVerifyEmail => 'छात्र / .edu ईमेल';

  @override
  String get studentOffersVerifyBoth => 'ID कार्ड + ईमेल';

  @override
  String get studentOffersVerifyBadgeBoth => 'दोनों (ID + ईमेल)';

  @override
  String get studentOffersVerifyReminder =>
      'बुकिंग या खरीदारी से पहले हमेशा वर्तमान नियम, पात्रता, आयु/रूट सीमाएँ और आधिकारिक पोर्टल की शर्तें जाँच लें।';

  @override
  String get statementProgressTitle => 'स्टेटमेंट का विश्लेषण हो रहा है';

  @override
  String get statementProgressStageReading =>
      'स्टेटमेंट फ़ाइल पढ़ी जा रही है...';

  @override
  String get statementProgressStageCheckingText =>
      'चयन योग्य PDF टेक्स्ट जाँचा जा रहा है...';

  @override
  String statementProgressStageRunningOcr(int current, int total) {
    return 'पृष्ठ $current / $total पर OCR चल रहा है...';
  }

  @override
  String get statementProgressStageRunningOcrGeneric =>
      'स्कैन किए गए पृष्ठों पर OCR चल रहा है...';

  @override
  String get statementProgressStageParsing => 'लेन-देन पार्स किए जा रहे हैं...';

  @override
  String get statementProgressStagePreview =>
      'पूर्वावलोकन और CA रिपोर्ट तैयार की जा रही है...';

  @override
  String statementProgressPagesRemaining(
    int current,
    int total,
    int remaining,
  ) {
    return 'पृष्ठ $current / $total पूर्ण • $remaining शेष';
  }

  @override
  String statementProgressLinesFound(int count) {
    return '$count पंक्तियाँ पढ़ी गईं';
  }

  @override
  String statementProgressTxFound(int count) {
    return '$count लेन-देन मिले';
  }

  @override
  String get statementProgressTip1 =>
      'सब कुछ आपके डिवाइस पर स्थानीय रूप से चलता है — आपका स्टेटमेंट कहीं बाहर नहीं जाता।';

  @override
  String get statementProgressTip2 =>
      'स्कैन किए गए PDF में थोड़ा समय लगता है क्योंकि हर पृष्ठ को सटीक राशियों के लिए पढ़ा जाता है।';

  @override
  String get statementProgressTip3 =>
      'बैलेंस बदलने से पहले आप डुप्लिकेट जाँच सकते हैं और श्रेणियाँ संपादित कर सकते हैं।';

  @override
  String get statementProgressCancelling =>
      'सुरक्षित रूप से रद्द किया जा रहा है...';

  @override
  String get statementImportCancelled => 'स्टेटमेंट आयात रद्द कर दिया गया।';

  @override
  String get statementProgressStatusWarming => 'लोकल स्कैनर तैयार हो रहा है...';

  @override
  String get statementProgressStatusScanning =>
      'तारीख, विवरण और राशि के लिए पृष्ठ स्कैन हो रहे हैं...';

  @override
  String get statementProgressStatusStitching =>
      'कई पंक्तियों और पेज ब्रेक के लेन-देन जोड़े जा रहे हैं...';

  @override
  String get statementProgressStatusFinishing =>
      'कुल राशि की जाँच और श्रेणियाँ क्रमबद्ध हो रही हैं...';
}
