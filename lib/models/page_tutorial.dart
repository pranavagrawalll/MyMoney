import 'package:material_ui/material_ui.dart';

/// A single guided step within a page-scoped tutorial.
class TutorialStep {
  final String title;
  final String description;
  final IconData icon;
  final String? tip;

  /// Optional target identifier matched against `TutorialAnchor` widgets or
  /// `PageTutorialOverlay.targetKeys` for spotlight cutout & nearby card
  /// positioning.
  final String? targetId;

  /// Preferred fallback card alignment when [targetId] is not mounted or is
  /// outside the visible viewport.
  final Alignment fallbackAlignment;

  /// Optional normalized spotlight region (`0..1` coordinates relative to the
  /// overlay bounds) used only when the live target widget is unavailable.
  final Rect? fallbackSpotlightFraction;

  /// Whether to prefer placing the coachmark card above the spotlight when
  /// both above and below have room.
  final bool preferAbove;

  const TutorialStep({
    required this.title,
    required this.description,
    required this.icon,
    this.tip,
    this.targetId,
    this.fallbackAlignment = const Alignment(0, 0.72),
    this.fallbackSpotlightFraction,
    this.preferAbove = false,
  });
}

/// Complete tutorial definition for a single page or route.
class PageTutorial {
  final String pageKey;
  final String pageTitle;
  final List<TutorialStep> steps;

  const PageTutorial({
    required this.pageKey,
    required this.pageTitle,
    required this.steps,
  });
}

/// Catalog of per-page guided tutorials across MyMoney.
abstract final class PageTutorials {
  static const String overviewKey = 'overview';
  static const String transactionsKey = 'transactions';
  static const String analysisKey = 'analysis';
  static const String investmentKey = 'investment';
  static const String suggestionsKey = 'suggestions';
  static const String newsKey = 'news';
  static const String moreKey = 'more';
  static const String refundTrackerKey = 'refund_tracker';
  static const String budgetsKey = 'analysis_budgets';
  static const String emergencyKey = 'analysis_emergency';
  static const String autopayKey = 'analysis_autopay';
  static const String lendingKey = 'analysis_lending';
  static const String safekeepingKey = 'analysis_safekeeping';
  static const String individualsKey = 'analysis_individuals';
  static const String marketWatchKey = 'investment_market_watch';
  static const String analyticalGraphsKey = 'investment_analytical_graphs';

  static const List<PageTutorial> all = [
    overview,
    transactions,
    analysis,
    investment,
    marketWatch,
    analyticalGraphs,
    suggestions,
    news,
    more,
    refundTracker,
    budgets,
    emergency,
    autopay,
    lending,
    safekeeping,
    individuals,
  ];

  static final Map<String, PageTutorial> _byKey = {
    for (final t in all) t.pageKey: t,
  };

  static PageTutorial? byKey(String pageKey) => _byKey[pageKey];

  static const PageTutorial overview = PageTutorial(
    pageKey: overviewKey,
    pageTitle: 'Home',
    steps: [
      TutorialStep(
        title: 'Your Available Balance',
        description:
            'Total Balance tracks only your liquid money across Cash, Card, and UPI. Investments stay strictly separate.',
        icon: Icons.account_balance_wallet_rounded,
        tip: 'Tap any account card to drill into its balance.',
        targetId: 'overview.balance',
        fallbackAlignment: Alignment(0, -0.58),
      ),
      TutorialStep(
        title: 'Quick Money Actions',
        description:
            'Use Add Transaction, Transfer, Emergency, or Import Statement to log money movement. Transfers never inflate income or expenses.',
        icon: Icons.swap_horiz_rounded,
        targetId: 'overview.actions',
        fallbackAlignment: Alignment(0, -0.22),
      ),
      TutorialStep(
        title: 'Budgets & Savings Goal',
        description:
            'Monitor your monthly budget limit and savings goal progress directly from the dashboard.',
        icon: Icons.track_changes_rounded,
        targetId: 'overview.budget',
        fallbackAlignment: Alignment(0, 0.10),
      ),
      TutorialStep(
        title: 'Cash, Card & UPI Accounts',
        description:
            'Review individual balances across your liquid accounts and jump to Manage Accounts whenever needed.',
        icon: Icons.credit_card_rounded,
        targetId: 'overview.accounts',
        fallbackAlignment: Alignment(0, 0.36),
      ),
      TutorialStep(
        title: 'Trackers & Recent Activity',
        description:
            'Open Refunds, Autopay, Lending, Safekeeping, or Live Markets, and check your latest transactions below.',
        icon: Icons.insights_rounded,
        tip: 'Try Liquid Glass / Translucent mode in Appearance Studio for subtle frosted glass cards.',
        targetId: 'overview.recent',
        fallbackAlignment: Alignment(0, 0.68),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial transactions = PageTutorial(
    pageKey: transactionsKey,
    pageTitle: 'Transactions',
    steps: [
      TutorialStep(
        title: 'Search & Multi-Filters',
        description:
            'Filter entries by type, payment method, account, category, date range, or amount to find any debit, credit, or transfer.',
        icon: Icons.filter_list_rounded,
        targetId: 'transactions.search',
        fallbackAlignment: Alignment(0, -0.60),
      ),
      TutorialStep(
        title: 'Import, Scan & Add',
        description:
            'Import bank statements, scan receipts, transfer between accounts, or add a transaction from the quick toolbar.',
        icon: Icons.upload_file_rounded,
        targetId: 'transactions.actions',
        fallbackAlignment: Alignment(0, -0.35),
      ),
      TutorialStep(
        title: 'List & Calendar Views',
        description:
            'Switch between the detailed List view and the monthly Calendar view to spot spending patterns by day.',
        icon: Icons.calendar_month_rounded,
        targetId: 'transactions.view',
        fallbackAlignment: Alignment(0, -0.10),
      ),
      TutorialStep(
        title: 'Duplicate Charge Detection',
        description:
            'Possible double debits and matching refund credits are flagged automatically so you can track reversals in one tap.',
        icon: Icons.content_copy_rounded,
        targetId: 'transactions.duplicates',
        fallbackAlignment: Alignment(0, 0.25),
      ),
      TutorialStep(
        title: 'Bulk Actions & Safe Undo',
        description:
            'Select multiple entries to clean up faster. Deleted items can be restored right away from Undo or recovered in Trash.',
        icon: Icons.restore_from_trash_rounded,
        targetId: 'transactions.list',
        fallbackAlignment: Alignment(0, 0.65),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial analysis = PageTutorial(
    pageKey: analysisKey,
    pageTitle: 'Analysis',
    steps: [
      TutorialStep(
        title: 'Switch Between Trackers & Sub-Tabs',
        description:
            'Use these chips to jump across Analytics, Budgets, Emergency, Refunds, Autopay, Lending & Borrowing, Safekeeping, and Individuals.',
        icon: Icons.view_carousel_outlined,
        tip: 'Every sub-tab stays right inside Analysis and has its own guide.',
        targetId: 'analysis.sections',
        fallbackAlignment: Alignment(0, -0.66),
      ),
      TutorialStep(
        title: 'Monthly & Overall Savings',
        description:
            'Compare net savings for the current month alongside all-time net cash flow based only on real income and expenses.',
        icon: Icons.savings_outlined,
        targetId: 'analysis.savings',
        fallbackAlignment: Alignment(0, -0.30),
      ),
      TutorialStep(
        title: 'Invested Amount (Separate)',
        description:
            'Your invested principal is shown separately so you can review wealth deployed without inflating liquid Total Balance.',
        icon: Icons.trending_up_rounded,
        targetId: 'analysis.invested',
        fallbackAlignment: Alignment(0, -0.04),
      ),
      TutorialStep(
        title: 'Commitments Summary',
        description:
            'Keep track of pending lending receivables, safekeeping balances, and ongoing financial commitments in one snapshot.',
        icon: Icons.handshake_outlined,
        targetId: 'analysis.commitments',
        fallbackAlignment: Alignment(0, 0.20),
      ),
      TutorialStep(
        title: 'Income vs. Expense Cashflow',
        description:
            'Visual ratio bars compare monthly and overall income against expenses (including investment buys, excluding transfers).',
        icon: Icons.analytics_rounded,
        targetId: 'analysis.cashflow',
        fallbackAlignment: Alignment(0, 0.45),
        preferAbove: true,
      ),
      TutorialStep(
        title: 'Accounts, Charts & Categories',
        description:
            'Scroll down to break down spending by Cash, Card, UPI accounts, interactive charts, and top expense categories.',
        icon: Icons.pie_chart_outline_rounded,
        targetId: 'analysis.charts',
        fallbackAlignment: Alignment(0, 0.68),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial investment = PageTutorial(
    pageKey: investmentKey,
    pageTitle: 'Investment',
    steps: [
      TutorialStep(
        title: 'Portfolio, Market Watch & Graphs',
        description:
            'Switch between your Portfolio holdings, live Market Watch quotes, and Analytical Graphs for historical trends.',
        icon: Icons.segment_rounded,
        targetId: 'investment.modes',
        fallbackAlignment: Alignment(0, -0.62),
      ),
      TutorialStep(
        title: 'Separate from Total Balance',
        description:
            'Holdings and market values live here and are never mixed into your Cash, Card, or UPI Total Balance.',
        icon: Icons.trending_up_rounded,
        targetId: 'investment.summary',
        fallbackAlignment: Alignment(0, -0.32),
      ),
      TutorialStep(
        title: 'Refresh Prices & Search Holdings',
        description:
            'Pull live public market prices on demand and search across Gold, Silver, Stocks, Mutual Funds, and other assets.',
        icon: Icons.refresh_rounded,
        targetId: 'investment.actions',
        fallbackAlignment: Alignment(0, 0.0),
      ),
      TutorialStep(
        title: 'Buy & Sell Syncs Accounts',
        description:
            'Buying deducts from the chosen account as an investment expense; selling credits proceeds back and prevents over-selling.',
        icon: Icons.sync_alt_rounded,
        targetId: 'investment.holdings',
        fallbackAlignment: Alignment(0, 0.35),
      ),
      TutorialStep(
        title: 'CAS Import & Price History',
        description:
            'Track imported CAS holdings alongside daily price history and interactive zoomable charts.',
        icon: Icons.show_chart_rounded,
        targetId: 'investment.charts',
        fallbackAlignment: Alignment(0, 0.66),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial suggestions = PageTutorial(
    pageKey: suggestionsKey,
    pageTitle: 'Suggestions',
    steps: [
      TutorialStep(
        title: 'Save More vs. Grow Money',
        description:
            'Switch between practical expense-saving tips and educational growth insights tailored to your data.',
        icon: Icons.lightbulb_outline_rounded,
        targetId: 'suggestions.tabs',
        fallbackAlignment: Alignment(0, -0.58),
      ),
      TutorialStep(
        title: 'What-If Cutback Simulator',
        description:
            'Test percentage cutbacks on your top spending categories to see how much extra you can save each month.',
        icon: Icons.tune_rounded,
        targetId: 'suggestions.whatif',
        fallbackAlignment: Alignment(0, -0.15),
      ),
      TutorialStep(
        title: 'Smart Allocation & Market Trends',
        description:
            'Explore allocation suggestions and historical Gold/Silver trend snapshots built from stored public price history.',
        icon: Icons.pie_chart_rounded,
        targetId: 'suggestions.planner',
        fallbackAlignment: Alignment(0, 0.25),
      ),
      TutorialStep(
        title: 'One-Tap Actions & Risk Notes',
        description:
            'Jump directly to matching budgets, categories, or autopay reminders, and review risk disclosures anytime.',
        icon: Icons.arrow_forward_rounded,
        targetId: 'suggestions.actions',
        fallbackAlignment: Alignment(0, 0.66),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial news = PageTutorial(
    pageKey: newsKey,
    pageTitle: 'Finance News',
    steps: [
      TutorialStep(
        title: 'Curated Finance Headlines',
        description:
            'Browse personal finance and market news right inside MyMoney without cluttering your transaction ledger.',
        icon: Icons.newspaper_rounded,
        targetId: 'news.feed',
        fallbackAlignment: Alignment(0, -0.35),
      ),
      TutorialStep(
        title: 'Control the News Feed',
        description:
            'Turn the news feed on or off anytime to keep the app distraction-free or focused purely on bookkeeping.',
        icon: Icons.toggle_on_outlined,
        targetId: 'news.toggle',
        fallbackAlignment: Alignment(0, 0.05),
      ),
      TutorialStep(
        title: 'Open Articles & Refresh',
        description:
            'Tap any headline to read the full article externally or pull down to check for fresh market updates.',
        icon: Icons.open_in_new_rounded,
        targetId: 'news.actions',
        fallbackAlignment: Alignment(0, 0.55),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial more = PageTutorial(
    pageKey: moreKey,
    pageTitle: 'More',
    steps: [
      TutorialStep(
        title: 'Account & Language Settings',
        description:
            'Manage your profile, cloud sync status, app lock security, theme customization (including Liquid Glass / Translucent mode), and language preferences.',
        icon: Icons.manage_accounts_outlined,
        targetId: 'more.account',
        fallbackAlignment: Alignment(0, -0.58),
      ),
      TutorialStep(
        title: 'AI Planning & Offers',
        description:
            'Open the AI Assistant, Suggestions, Finance News, Card Offers, and Student Offers from one organized menu.',
        icon: Icons.auto_awesome_outlined,
        targetId: 'more.planning',
        fallbackAlignment: Alignment(0, -0.18),
      ),
      TutorialStep(
        title: 'Tools, Trackers & Exports',
        description:
            'Access Budgets, Lending, Safekeeping, Individuals, Household, Refunds, Autopay, GST, Smart Calculator, and Export Data (choose Regular Report or CA Report in your preferred format & save location).',
        icon: Icons.grid_view_rounded,
        targetId: 'more.tools',
        fallbackAlignment: Alignment(0, 0.22),
      ),
      TutorialStep(
        title: 'Control Guided Tutorials',
        description:
            'Use the Tutorials toggle here anytime to turn page guides back on or reset skipped pages.',
        icon: Icons.school_outlined,
        tip: 'Skipping a page only hides that page\'s guide.',
        targetId: 'more.tutorials',
        fallbackAlignment: Alignment(0, 0.68),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial refundTracker = PageTutorial(
    pageKey: refundTrackerKey,
    pageTitle: 'Refund Tracker',
    steps: [
      TutorialStep(
        title: 'Standard vs. RBI Protection Mode',
        description:
            'Switch between Standard tracking and RBI guidelines (T+1 / T+5 deadlines with ₹100/day delay compensation).',
        icon: Icons.shield_outlined,
        targetId: 'refund.mode',
        fallbackAlignment: Alignment(0, -0.58),
      ),
      TutorialStep(
        title: 'Add & Filter Blocked Refunds',
        description:
            'Log failed payments, duplicate charges, or merchant refunds and track days held with ETA alerts.',
        icon: Icons.add_card_rounded,
        targetId: 'refund.add',
        fallbackAlignment: Alignment(0, -0.22),
      ),
      TutorialStep(
        title: 'Expected Refund Formula',
        description:
            'In RBI mode, Expected Refund equals Original Amount + Compensation (no interest added) so totals stay accurate.',
        icon: Icons.summarize_outlined,
        targetId: 'refund.summary',
        fallbackAlignment: Alignment(0, 0.16),
      ),
      TutorialStep(
        title: 'Interest Breakdown Dropdown',
        description:
            'Expand the breakdown dropdown to compare simple vs. daily compound opportunity interest or adjust the reference rate.',
        icon: Icons.calculate_outlined,
        targetId: 'refund.breakdown',
        fallbackAlignment: Alignment(0, 0.62),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial budgets = PageTutorial(
    pageKey: budgetsKey,
    pageTitle: 'Budgets',
    steps: [
      TutorialStep(
        title: 'Monthly & Category Limits',
        description:
            'Set an overall monthly budget and per-category caps to get warned before you overspend.',
        icon: Icons.account_balance_wallet_outlined,
        targetId: 'budgets.header',
        fallbackAlignment: Alignment(0, -0.55),
      ),
      TutorialStep(
        title: 'Budget Progress & Alerts',
        description:
            'Track live usage against each limit. Emergency expenses are always excluded from standard budget usage.',
        icon: Icons.track_changes_rounded,
        targetId: 'budgets.summary',
        fallbackAlignment: Alignment(0, -0.10),
      ),
      TutorialStep(
        title: 'Add or Edit Budgets',
        description:
            'Create new category budgets or adjust limits anytime without leaving Analysis.',
        icon: Icons.add_circle_outline_rounded,
        targetId: 'budgets.list',
        fallbackAlignment: Alignment(0, 0.45),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial emergency = PageTutorial(
    pageKey: emergencyKey,
    pageTitle: 'Emergency',
    steps: [
      TutorialStep(
        title: 'Dedicated Emergency Log',
        description:
            'Emergency expenses deduct from your selected account and require a reason, while staying excluded from standard budgets.',
        icon: Icons.emergency_outlined,
        targetId: 'emergency.header',
        fallbackAlignment: Alignment(0, -0.52),
      ),
      TutorialStep(
        title: 'Review & Manage Entries',
        description:
            'Inspect your emergency total and tap any entry to edit its reason or restore accidental deletions.',
        icon: Icons.history_rounded,
        targetId: 'emergency.list',
        fallbackAlignment: Alignment(0, 0.35),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial autopay = PageTutorial(
    pageKey: autopayKey,
    pageTitle: 'Autopay',
    steps: [
      TutorialStep(
        title: 'Recurring Mandates & Bills',
        description:
            'Keep subscriptions, EMIs, and scheduled debits in one place so you never miss an upcoming charge.',
        icon: Icons.notifications_active_outlined,
        targetId: 'autopay.header',
        fallbackAlignment: Alignment(0, -0.58),
      ),
      TutorialStep(
        title: 'Active Total & Upcoming Alerts',
        description:
            'See how many mandates are active and what amount is scheduled soon.',
        icon: Icons.summarize_outlined,
        targetId: 'autopay.summary',
        fallbackAlignment: Alignment(0, -0.15),
      ),
      TutorialStep(
        title: 'Manage Every Mandate',
        description:
            'Add, pause, edit, or delete mandates safely with Undo support.',
        icon: Icons.list_alt_rounded,
        targetId: 'autopay.list',
        fallbackAlignment: Alignment(0, 0.42),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial lending = PageTutorial(
    pageKey: lendingKey,
    pageTitle: 'Lending & Borrowing',
    steps: [
      TutorialStep(
        title: 'IOU Ledger & Loan Calculator',
        description:
            'Switch between tracking money lent/borrowed and calculating loan EMIs right inside Analysis.',
        icon: Icons.swap_horiz_rounded,
        targetId: 'lending.tabs',
        fallbackAlignment: Alignment(0, -0.55),
      ),
      TutorialStep(
        title: 'Add a New IOU',
        description:
            'Record who owes whom with optional interest, due dates, and custom reminders.',
        icon: Icons.add_rounded,
        targetId: 'lending.add',
        fallbackAlignment: Alignment(0, -0.30),
      ),
      TutorialStep(
        title: 'Receivables vs. Payables',
        description:
            'Your lent and borrowed totals stay strictly separate from liquid Total Balance.',
        icon: Icons.balance_rounded,
        targetId: 'lending.summary',
        fallbackAlignment: Alignment(0, 0.12),
      ),
      TutorialStep(
        title: 'Repayments & Due Alerts',
        description:
            'Track partial repayments and overdue reminders for every person.',
        icon: Icons.handshake_outlined,
        targetId: 'lending.entries',
        fallbackAlignment: Alignment(0, 0.55),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial safekeeping = PageTutorial(
    pageKey: safekeepingKey,
    pageTitle: 'Safekeeping',
    steps: [
      TutorialStep(
        title: 'Record Safekeeping Money',
        description:
            'Log funds kept with others or held for others without mixing them into Cash, Card, or UPI spending.',
        icon: Icons.add_rounded,
        targetId: 'safekeeping.add',
        fallbackAlignment: Alignment(0, -0.55),
      ),
      TutorialStep(
        title: 'Open Given & Taken Balances',
        description:
            'Monitor how much is currently out for safekeeping and how much you hold for others.',
        icon: Icons.lock_outline_rounded,
        targetId: 'safekeeping.summary',
        fallbackAlignment: Alignment(0, -0.10),
      ),
      TutorialStep(
        title: 'History & Mark Returned',
        description:
            'Edit entries, mark them returned, or undo accidental deletions anytime.',
        icon: Icons.history_rounded,
        targetId: 'safekeeping.history',
        fallbackAlignment: Alignment(0, 0.40),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial individuals = PageTutorial(
    pageKey: individualsKey,
    pageTitle: 'Individuals',
    steps: [
      TutorialStep(
        title: 'Search Any Person',
        description:
            'Find combined Lending, Safekeeping, and Household balances for any individual in one view.',
        icon: Icons.search_rounded,
        targetId: 'individuals.search',
        fallbackAlignment: Alignment(0, -0.55),
      ),
      TutorialStep(
        title: 'Per-Person Net Position',
        description:
            'Review total receivable, total payable, and net balance per person at a glance.',
        icon: Icons.people_outline_rounded,
        targetId: 'individuals.summary',
        fallbackAlignment: Alignment(0, 0.10),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial marketWatch = PageTutorial(
    pageKey: marketWatchKey,
    pageTitle: 'Market Watch',
    steps: [
      TutorialStep(
        title: 'Switch Portfolio, Market & Graphs',
        description:
            'Use these mode buttons anytime to jump between your holdings, live quotes, and analytical charts.',
        icon: Icons.segment_rounded,
        targetId: 'investment.modes',
        fallbackAlignment: Alignment(0, -0.62),
      ),
      TutorialStep(
        title: 'Search & Filter Live Rates',
        description:
            'Search across Gold, Silver, Stocks, ETFs, and supported commodities to check live public prices.',
        icon: Icons.search_rounded,
        targetId: 'market.search',
        fallbackAlignment: Alignment(0, -0.25),
      ),
      TutorialStep(
        title: 'Live Market Feed',
        description:
            'Tap any instrument to inspect its chart, compare timeframes, or pull fresh prices.',
        icon: Icons.price_change_outlined,
        targetId: 'market.list',
        fallbackAlignment: Alignment(0, 0.35),
        preferAbove: true,
      ),
    ],
  );

  static const PageTutorial analyticalGraphs = PageTutorial(
    pageKey: analyticalGraphsKey,
    pageTitle: 'Analytical Graphs',
    steps: [
      TutorialStep(
        title: 'Switch Portfolio, Market & Graphs',
        description:
            'Jump back to your Portfolio or live Market Watch quotes from the top mode switcher.',
        icon: Icons.segment_rounded,
        targetId: 'investment.modes',
        fallbackAlignment: Alignment(0, -0.62),
      ),
      TutorialStep(
        title: 'Interactive Chart Controls',
        description:
            'Search instruments and adjust chart periods or overlays to analyze historical price action.',
        icon: Icons.show_chart_rounded,
        targetId: 'market.search',
        fallbackAlignment: Alignment(0, -0.18),
      ),
      TutorialStep(
        title: 'Explore Price Trends',
        description:
            'Inspect zoomable graphs built from public historical market data.',
        icon: Icons.insights_rounded,
        targetId: 'market.list',
        fallbackAlignment: Alignment(0, 0.38),
        preferAbove: true,
      ),
    ],
  );
}
