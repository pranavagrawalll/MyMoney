import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/utils/fuzzy_search.dart';

/// A single structured topic inside a [ManualSection].
class ManualTopic {
  final String heading;
  final List<String> steps;
  final String? formula;
  final String? tip;

  const ManualTopic({
    required this.heading,
    required this.steps,
    this.formula,
    this.tip,
  });

  String get searchableText => [
        heading,
        ...steps,
        ?formula,
        ?tip,
      ].join(' ').toLowerCase();
}

/// Top-level expandable chapter in [UserManualScreen].
class ManualSection {
  final String id;
  final String category;
  final String title;
  final String summary;
  final IconData icon;
  final String? badge;
  final List<ManualTopic> topics;

  const ManualSection({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.icon,
    this.badge,
    required this.topics,
  });

  String get searchableText => [
        title,
        summary,
        ?badge,
        ...topics.map((t) => t.searchableText),
      ].join(' ').toLowerCase();
}

/// Dedicated, searchable, theme-aware in-app User Manual for MyMoney.
///
/// Covers navigation, accounting rules, Refund & RBI Protection Mode
/// (`RBI/DPSS/2026-27/484`), Investments & Suggestions, Guided Tutorials &
/// Permissions, and Privacy/Security/Cloud Sync in `en`, `hi`, and `mr`.
class UserManualScreen extends StatefulWidget {
  final ThemePalette? palette;

  const UserManualScreen({super.key, this.palette});

  @override
  State<UserManualScreen> createState() => _UserManualScreenState();
}

class _UserManualScreenState extends State<UserManualScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'all';
  final Set<String> _expandedIds = <String>{'getting_started'};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ThemePalette _effectivePalette(BuildContext context) {
    if (widget.palette != null) return widget.palette!;
    final scheme = Theme.of(context).colorScheme;
    return ThemePalette(
      accent: scheme.primary,
      background: Theme.of(context).scaffoldBackgroundColor,
      card: scheme.surfaceContainerLow,
      chart: scheme.secondary,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = _effectivePalette(context);
    final lang = Localizations.localeOf(context).languageCode;

    final allSections = _buildManualSections(lang);
    final categories = _buildCategories(lang);
    final normalizedQuery = _query.trim();

    final filteredSections = allSections.where((section) {
      if (_selectedCategory != 'all' && section.category != _selectedCategory) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      return FuzzySearch.matches(
        query: normalizedQuery,
        fields: [section.title, section.summary, section.searchableText],
      );
    }).toList();

    final allExpanded = filteredSections.isNotEmpty &&
        filteredSections.every((s) => _expandedIds.contains(s.id));

    final liquidGlass = LiquidGlassScope.of(context);
    return Scaffold(
      backgroundColor: liquidGlass ? Colors.transparent : palette.background,
      appBar: AppBar(
        backgroundColor: liquidGlass ? null : palette.background,
        elevation: 0,
        title: Text(l10n.userManualTitle),
        actions: [
          if (filteredSections.isNotEmpty)
            TextButton.icon(
              key: const ValueKey('user_manual_toggle_all'),
              onPressed: () {
                setState(() {
                  if (allExpanded) {
                    for (final s in filteredSections) {
                      _expandedIds.remove(s.id);
                    }
                  } else {
                    for (final s in filteredSections) {
                      _expandedIds.add(s.id);
                    }
                  }
                });
              },
              icon: Icon(
                allExpanded ? Icons.unfold_less_rounded : Icons.unfold_more_rounded,
                size: 18,
              ),
              label: Text(
                allExpanded
                    ? l10n.userManualCollapseAll
                    : l10n.userManualExpandAll,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
              children: [
                _buildHeroCard(theme, palette, l10n, allSections.length),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('user_manual_search_field'),
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _query = value;
                      if (value.trim().isNotEmpty) {
                        final q = value.trim().toLowerCase();
                        for (final s in allSections) {
                          if (s.searchableText.contains(q)) {
                            _expandedIds.add(s.id);
                          }
                        }
                      }
                    });
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: liquidGlass
                        ? palette.card.withValues(
                            alpha: theme.brightness == Brightness.dark
                                ? 0.22
                                : 0.26,
                          )
                        : palette.card,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: l10n.userManualSearchHint,
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: l10n.userManualClearSearch,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close, size: 18),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: categories.map((cat) {
                    final selected = _selectedCategory == cat.key;
                    return ChoiceChip(
                      key: ValueKey('user_manual_filter_${cat.key}'),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: Text(cat.label),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = cat.key;
                          if (cat.key != 'all') {
                            for (final s in allSections) {
                              if (s.category == cat.key) {
                                _expandedIds.add(s.id);
                              }
                            }
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                if (filteredSections.isEmpty)
                  Card(
                    color: liquidGlass ? null : palette.card,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: theme.colorScheme.outline.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 38,
                            color: palette.accent.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.userManualNoMatches,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _selectedCategory = 'all';
                              });
                            },
                            icon: const Icon(Icons.clear_all_rounded, size: 18),
                            label: Text(l10n.userManualClearFilters),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final section in filteredSections)
                    _buildSectionCard(theme, palette, section, normalizedQuery),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    l10n.userManualFooter,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    ThemeData theme,
    ThemePalette palette,
    AppLocalizations l10n,
    int sectionCount,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: palette.accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.userManualTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.userManualSubtitle,
                  style: TextStyle(
                    fontSize: 12.8,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _pill(palette, '$sectionCount Chapters'),
                    _pill(palette, 'RBI/DPSS/2026-27/484'),
                    _pill(palette, 'EN · हि · मर'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(ThemePalette palette, String text) {
    final liquidGlass = LiquidGlassScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: liquidGlass
            ? palette.accent.withValues(alpha: 0.14)
            : palette.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.accent.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: palette.accent,
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme,
    ThemePalette palette,
    ManualSection section,
    String normalizedQuery,
  ) {
    final isExpanded = normalizedQuery.isNotEmpty || _expandedIds.contains(section.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: ValueKey('user_manual_section_${section.id}'),
        color: LiquidGlassScope.of(context) ? null : palette.card,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: (isExpanded ? palette.accent : theme.colorScheme.outline)
                .withValues(alpha: isExpanded ? 0.36 : 0.26),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: ValueKey('user_manual_tile_${section.id}_$isExpanded'),
            initiallyExpanded: isExpanded,
            onExpansionChanged: (open) {
              setState(() {
                if (open) {
                  _expandedIds.add(section.id);
                } else {
                  _expandedIds.remove(section.id);
                }
              });
            },
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(section.icon, color: palette.accent, size: 20),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    section.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (section.badge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      section.badge!,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                section.summary,
                style: TextStyle(
                  fontSize: 12.2,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              for (var i = 0; i < section.topics.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.35),
                    ),
                  ),
                _buildTopic(theme, palette, section.topics[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopic(
    ThemeData theme,
    ThemePalette palette,
    ManualTopic topic,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          topic.heading,
          style: TextStyle(
            fontSize: 13.8,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < topic.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 19,
                  height: 19,
                  margin: const EdgeInsets.only(top: 1, right: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    topic.steps[i],
                    style: TextStyle(
                      fontSize: 12.6,
                      height: 1.4,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (topic.formula != null) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.functions_rounded, size: 16, color: palette.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topic.formula!,
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (topic.tip != null) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.tips_and_updates_outlined,
                  size: 15,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topic.tip!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<({String key, String label})> _buildCategories(String lang) {
    if (lang == 'hi') {
      return const [
        (key: 'all', label: 'सभी'),
        (key: 'navigation', label: 'नेविगेशन'),
        (key: 'balances', label: 'बैलेंस'),
        (key: 'refunds', label: 'रिफंड व RBI'),
        (key: 'investments', label: 'निवेश'),
        (key: 'tutorials', label: 'ट्यूटोरियल'),
        (key: 'security', label: 'सुरक्षा व सिंक'),
      ];
    }
    if (lang == 'mr') {
      return const [
        (key: 'all', label: 'सर्व'),
        (key: 'navigation', label: 'नेव्हिगेशन'),
        (key: 'balances', label: 'शिल्लक'),
        (key: 'refunds', label: 'परतावा व RBI'),
        (key: 'investments', label: 'गुंतवणूक'),
        (key: 'tutorials', label: 'मार्गदर्शक'),
        (key: 'security', label: 'सुरक्षा व सिंक'),
      ];
    }
    return const [
      (key: 'all', label: 'All'),
      (key: 'navigation', label: 'Navigation'),
      (key: 'balances', label: 'Balances'),
      (key: 'refunds', label: 'Refunds & RBI'),
      (key: 'investments', label: 'Investments'),
      (key: 'tutorials', label: 'Tutorials'),
      (key: 'security', label: 'Security & Sync'),
    ];
  }

  List<ManualSection> _buildManualSections(String lang) {
    if (lang == 'hi') return _hindiSections;
    if (lang == 'mr') return _marathiSections;
    return _englishSections;
  }
}

const List<ManualSection> _englishSections = [
  ManualSection(
    id: 'getting_started',
    category: 'navigation',
    title: '1. Getting Started & Navigation',
    summary:
        'Main tabs, mobile bottom bar labels, and embedded Analysis workspace tools.',
    icon: Icons.explore_outlined,
    badge: 'Basics',
    topics: [
      ManualTopic(
        heading: 'Main Tabs & Mobile Bottom Navigation',
        steps: [
          'Home / Overview: Shows your liquid Total Balance (Cash + Card + UPI), quick actions, monthly budget & savings goal progress, accounts, and recent activity.',
          'Transactions: Search and multi-filter entries, import bank statements, scan bills, switch between List and Calendar views, detect duplicate charges, and use bulk actions with Undo.',
          'Analysis: Central workspace for Analytics, charts, and embedded sub-features.',
          'Investment: Switch between Portfolio holdings, live Market Watch quotes, and Analytical Graphs.',
          'Suggestions: Expense-saving tips, the What-If cutback simulator, Smart Allocation planner, and risk notes.',
          'News: Optional curated personal finance headlines (can be toggled on or off).',
          'More: Language, account security, AI tools, calculators, Trash recovery, Guided Tutorials toggle, and this User Manual.',
        ],
        tip: 'On mobile screens, every bottom navigation icon keeps its label visible and wraps multi-word labels word-wise without mid-word breaks.',
      ),
      ManualTopic(
        heading: 'Embedded Sub-Tabs & Workspace Tools Inside Analysis',
        steps: [
          'Analytics: Monthly & overall savings, invested principal (kept separate), commitments snapshot, income vs. expense ratio bars, and account/category breakdowns.',
          'Budgets: Overall monthly limits and per-category caps with overspending alerts.',
          'Emergency: Dedicated log of emergency expenses requiring a reason and excluded from standard budgets.',
          'Refunds: Standard and RBI Protection Mode tracking for failed or pending reversals.',
          'Autopay: Scheduled mandates, EMIs, and subscriptions with upcoming alerts.',
          'Lending & Borrowing: Opens directly inside Analysis (matching Autopay) with the IOU ledger and built-in Loan EMI Calculator.',
          'Safekeeping: Opens directly inside Analysis to track money given/taken for safekeeping with Mark Returned and Undo.',
          'Individuals: Unified per-person net balance combining Lending, Safekeeping, and Group Splitting entries.',
        ],
        tip: 'Opening tools from Home, More, or Analysis keeps you inside the main app shell without jarring full-screen detours.',
      ),
    ],
  ),
  ManualSection(
    id: 'accounts_balances',
    category: 'balances',
    title: '2. Accounts, Transactions & Balance Separation',
    summary:
        'How Cash, Card, and UPI totals stay accurate with zero double-counting.',
    icon: Icons.account_balance_wallet_outlined,
    badge: 'Rules',
    topics: [
      ManualTopic(
        heading: 'Core Accounting Rules (Non-Negotiable)',
        steps: [
          'Total Balance counts ONLY liquid money across Cash + Card + UPI accounts.',
          'Investment holdings and market values are strictly separate and are NEVER added to Total Balance.',
          'Transfers move money between Cash, Card, and UPI without inflating income, expenses, or Total Balance.',
          'Investment BUY reduces the chosen account balance and counts as an investment expense (never counted as savings).',
          'Investment SELL credits sale proceeds back to the selected account and reduces holding quantity (over-selling is blocked).',
          'Emergency Transactions deduct from the chosen account, require a non-empty reason, and are strictly excluded from standard budget limits/usage.',
        ],
        formula: 'Total Balance = Cash + Card + UPI',
      ),
      ManualTopic(
        heading: 'Duplicate-Charge Detection & Safe Undo / Recovery',
        steps: [
          'MyMoney automatically flags potential double debits and matching refund credits so you can log reversals quickly.',
          'Deleting a transaction, safekeeping item, refund, or autopay mandate shows a floating Undo banner (or Cmd/Ctrl + Z on desktop).',
          'After the undo window ends, deleted transactions remain recoverable in More → Trash.',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'refunds_rbi',
    category: 'refunds',
    title: '3. Refunds & RBI Protection Mode',
    summary:
        'T + 1 vs. T + 5 deadlines, ₹100/day delay compensation, and interest breakdown.',
    icon: Icons.shield_outlined,
    badge: 'RBI 2026',
    topics: [
      ManualTopic(
        heading: 'Switching Between Standard Mode & RBI Protection Mode',
        steps: [
          'Open Analysis → Refunds (or open Refund Tracker from Home / More).',
          'Use the mode selector at the top to toggle between Standard Mode and RBI Protection Mode (RBI/DPSS/2026-27/484).',
          'Your chosen mode persists across sessions for your active account.',
        ],
      ),
      ManualTopic(
        heading: 'T + 1 vs. T + 5 Deadlines & Delay Compensation',
        steps: [
          'T + 1 Deadline: Applies to P2P UPI transfers, IMPS, and Card-to-Card reversals.',
          'T + 5 Deadline: Applies to Merchant UPI, ATM failed cash withdrawals, and PoS / E-commerce failed transactions.',
          'When tagging a refund entry, select its transaction type so deadline countdowns and overdue alerts calculate accurately.',
          'After the T + 1 or T + 5 deadline passes without reversal, RBI Protection Mode estimates delay compensation at ₹100/day.',
        ],
        formula: 'Estimated Compensation = Overdue Days × ₹100/day',
        tip: 'Actual bank credit depends on domestic transaction eligibility and bank verification under RBI/DPSS/2026-27/484.',
      ),
      ManualTopic(
        heading: 'Expected Refund vs. Interest Breakdown Dropdown',
        steps: [
          'In RBI Protection Mode, Expected Refund adds only the Original Amount and Estimated Compensation — interest is NOT added to Expected Refund.',
          'Expand the Interest Breakdown dropdown on a refund card to inspect optional opportunity-cost calculations.',
          'Simple Interest is calculated on the original blocked amount over the days held.',
          'Compound Interest (Daily) calculates on increasing daily balances so you can compare opportunity cost fairly without distorting your Expected Refund total.',
        ],
        formula: 'Expected Refund = Original Amount + Compensation (no interest added)',
      ),
    ],
  ),
  ManualSection(
    id: 'investments_suggestions',
    category: 'investments',
    title: '4. Investments, Market Watch & Suggestions',
    summary:
        'Separate portfolio tracking, live public quotes, CAS import, and What-If planning.',
    icon: Icons.trending_up_rounded,
    badge: 'Wealth',
    topics: [
      ManualTopic(
        heading: 'Portfolio, Market Watch & Analytical Graphs',
        steps: [
          'Portfolio: Tracks Gold, Silver, Stocks, Mutual Funds, ETFs, and CAS-imported holdings completely separate from Total Balance.',
          'Refresh Prices: Pulls free live public market quotes on demand—no paid APIs and no synthetic/estimated quotes.',
          'Market Watch & Analytical Graphs: Search instruments, inspect zoomable historical price charts, and compare timeframes.',
          'Recording a BUY/SELL syncs with the chosen Cash/Card/UPI account automatically.',
        ],
      ),
      ManualTopic(
        heading: 'Using Suggestions & What-If Cutback Tools Responsibly',
        steps: [
          'Save More tab: Identifies top expense categories and lets you simulate percentage cutbacks in the What-If planner.',
          'Grow Money tab: Presents informational asset notes and historical trend snapshots built from stored public price history.',
          'Smart Allocation & Risk Disclosures: Treat all planner outputs as informational budgeting guidance, never guaranteed returns or personalized financial advice.',
        ],
        tip: 'Use the one-tap action buttons inside Suggestions to jump straight to Budgets, Autopay, or filtered Transactions.',
      ),
    ],
  ),
  ManualSection(
    id: 'tutorials_permissions',
    category: 'tutorials',
    title: '5. Guided Tutorials & Permissions',
    summary:
        'Permission-first ordering, spotlight highlights, per-page Skip, and Reset all.',
    icon: Icons.school_outlined,
    badge: 'Guides',
    topics: [
      ManualTopic(
        heading: 'How Page & Sub-Tab Tutorials Work',
        steps: [
          'Permission-First Ordering: Tutorials never appear over or before an active permission prompt. Once permission dialogs finish, the active page guide appears cleanly.',
          'Spotlight Highlighting: The backdrop dims outside the active step target while keeping the highlighted control bright and clear. Tapping Next moves the spotlight and re-dims the previous control.',
          'Main tabs AND sub-tabs (Budgets, Emergency, Refunds, Autopay, Lending & Borrowing, Safekeeping, Individuals, Market Watch, Analytical Graphs) each have their own tailored guide.',
          'Tap Next to step forward and Done on the final step to finish that page guide.',
        ],
      ),
      ManualTopic(
        heading: 'Per-Page Skip & Re-Enabling From More',
        steps: [
          'Tapping Skip on any page or sub-tab disables the tutorial ONLY for that specific pageKey—other pages and sub-tabs keep their guides active.',
          'Open More → Tutorials card to turn tutorials globally On or Off.',
          'Tap Reset all (or turn the global switch back On) to clear all skipped pages and bring guided tips back everywhere.',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'security_sync_troubleshooting',
    category: 'security',
    title: '6. Privacy, Security, Cloud Sync & Troubleshooting',
    summary:
        'Account isolation, OTP / Spam folder notice, Supabase sync, and quick fixes.',
    icon: Icons.lock_outline_rounded,
    badge: 'Safety',
    topics: [
      ManualTopic(
        heading: 'Account Isolation & Local-First Storage',
        steps: [
          'Each account keeps isolated local data in mymoney.db and account-scoped preferences (including tutorial state and refund mode).',
          'App Lock adds an extra privacy barrier on supported devices using password/biometric checks.',
          'Optional Cloud Sync (Supabase) synchronizes your account records and preferences across devices; if realtime drops temporarily, the app falls back to periodic pull sync automatically.',
        ],
      ),
      ManualTopic(
        heading: 'OTP & Email Verification Checklist',
        steps: [
          'When verifying your email via OTP, check your Inbox first.',
          'If the verification code does not arrive within a minute, always check your Spam / Junk folder (and Promotions tab if using Gmail) before requesting a resend.',
          'Wait for the resend cooldown timer before requesting a fresh code so older codes do not conflict.',
        ],
        tip: 'Also double-check that your email address has no typos if no OTP arrives in Inbox or Spam / Junk.',
      ),
      ManualTopic(
        heading: 'Full Report Export: Regular vs. CA Report',
        steps: [
          'Open More → Export Data and choose Complete Export to see two report types: Regular Report (existing selectable-section export) and CA Report (Chartered Accountant–grade pack).',
          'Choose your preferred export format (PDF, Excel .xlsx, CSV, JSON, or Text .txt) and pick exactly where to save the file via your system save dialog.',
          'The CA Report organizes Executive & Accounting Summary, Cash/Card/UPI liquid balances, categorized income/expense ledger, internal transfer reconciliation, GSTIN & bill-scan references, Refunds & RBI Protection status, Lending/Safekeeping/Autopay schedules, and an Audit & Reconciliation Checklist.',
          'Disclaimer: The CA Report organizes user ledger data for convenience/CA review and does not replace statutory audit, tax filing, or formal CA/SEBI certification.',
        ],
      ),
      ManualTopic(
        heading: 'Liquid Glass / Translucent UI Option',
        steps: [
          'Open Appearance Studio from the theme button to toggle Liquid Glass / Translucent mode on or off.',
          'It adds subtle frosted backdrop blur, crisp hairline edges, and high-contrast translucent surfaces while preserving Deep Emerald (#064635) branding and all four dashboard layouts.',
          'On Web or reduced-motion devices, MyMoney automatically uses a smooth high-legibility translucent fallback without heavy blur.',
        ],
      ),
      ManualTopic(
        heading: 'Quick Troubleshooting Tips',
        steps: [
          'Tutorial not showing? Check More → Tutorials and tap Reset all, or confirm no permission prompt is active.',
          'Market quotes blank or stale? Pull to refresh on Market Watch; only verified live public sources are displayed (unsupported locations are intentionally omitted).',
          'Accidentally deleted an item? Tap Undo immediately or check More → Trash to recover deleted transactions.',
          'Need a backup or tax copy? Use More → Export Data to save your records anytime.',
        ],
      ),
    ],
  ),
];

const List<ManualSection> _hindiSections = [
  ManualSection(
    id: 'getting_started',
    category: 'navigation',
    title: '1. शुरुआत और नेविगेशन',
    summary:
        'मुख्य टैब, मोबाइल बॉटम बार लेबल और Analysis में एम्बेडेड वर्कस्पेस टूल्स।',
    icon: Icons.explore_outlined,
    badge: 'मूल बातें',
    topics: [
      ManualTopic(
        heading: 'मुख्य टैब और मोबाइल नेविगेशन',
        steps: [
          'Home / Overview: केवल लिक्विड कुल बैलेंस (Cash + Card + UPI), त्वरित कार्य, बजट व बचत लक्ष्य प्रगति, खाते और हालिया लेन-देन।',
          'Transactions: खोज व मल्टी-फ़िल्टर, बैंक स्टेटमेंट इम्पोर्ट, बिल स्कैन, लिस्ट व कैलेंडर व्यू, डुप्लीकेट चार्ज डिटेक्शन और Undo सहित बल्क एक्शन।',
          'Analysis: Analytics, चार्ट और सभी एम्बेडेड सब-फ़ीचर्स का मुख्य केंद्र।',
          'Investment: Portfolio होल्डिंग्स, लाइव Market Watch भाव और Analytical Graphs।',
          'Suggestions: बचत सुझाव, What-If कटौती सिम्युलेटर, स्मार्ट एलोकेशन और जोखिम नोट्स।',
          'News: वैकल्पिक व्यक्तिगत वित्त समाचार फ़ीड (चालू/बंद किया जा सकता है)।',
          'More: भाषा, खाता सुरक्षा, AI टूल्स, कैलकुलेटर, Trash रिकवरी, ट्यूटोरियल टॉगल और यह उपयोगकर्ता पुस्तिका।',
        ],
      ),
      ManualTopic(
        heading: 'Analysis के अंदर एम्बेडेड सब-टैब',
        steps: [
          'Analytics, Budgets, Emergency, Refunds, Autopay, Lending & Borrowing, Safekeeping और Individuals सभी एक ही मुख्य ऐप शेल में खुलते हैं।',
          'Lending & Borrowing और Safekeeping अब Autopay की तरह सीधे Analysis के भीतर खुलते हैं, अलग फ़ुल-स्क्रीन विंडो में नहीं।',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'accounts_balances',
    category: 'balances',
    title: '2. खाते, लेन-देन और बैलेंस पृथक्करण',
    summary: 'Cash, Card और UPI बैलेंस सटीक कैसे रहते हैं और दोहरी गिनती कैसे रुकती है।',
    icon: Icons.account_balance_wallet_outlined,
    badge: 'नियम',
    topics: [
      ManualTopic(
        heading: 'मुख्य लेखांकन नियम',
        steps: [
          'कुल बैलेंस में केवल Cash + Card + UPI खाते शामिल होते हैं। निवेश और मार्केट वैल्यू हमेशा अलग रहते हैं।',
          'ट्रांसफ़र केवल खातों के बीच पैसे भेजते हैं—इससे आय, खर्च या कुल बैलेंस नहीं बढ़ता।',
          'निवेश BUY चुने गए खाते से पैसे घटाता है और निवेश खर्च में गिना जाता है; इसे बचत नहीं माना जाता।',
          'निवेश SELL बिक्री की राशि वापस खाते में जोड़ता है और ओवर-सेलिंग को रोकता है।',
          'इमरजेंसी खर्च के लिए कारण लिखना ज़रूरी है और यह सामान्य बजट सीमा से अलग रहता है।',
        ],
        formula: 'कुल बैलेंस = Cash + Card + UPI',
      ),
      ManualTopic(
        heading: 'डुप्लीकेट जांच और सुरक्षित Undo',
        steps: [
          'संभावित डबल डेबिट और मैचिंग रिफंड क्रेडिट अपने आप फ़्लैग होते हैं।',
          'हटाए गए आइटम तुरंत Undo बैनर या बाद में More → Trash से वापस लाए जा सकते हैं।',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'refunds_rbi',
    category: 'refunds',
    title: '3. रिफंड और RBI सुरक्षा मोड',
    summary: 'T + 1 बनाम T + 5 समयसीमा, ₹100/दिन मुआवज़ा और ब्याज विवरण।',
    icon: Icons.shield_outlined,
    badge: 'RBI 2026',
    topics: [
      ManualTopic(
        heading: 'Standard और RBI Protection मोड',
        steps: [
          'Analysis → Refunds खोलें और ऊपर दिए गए विकल्प से Standard Mode या RBI Protection Mode (RBI/DPSS/2026-27/484) चुनें।',
          'T + 1 समयसीमा: P2P UPI, IMPS और Card-to-Card ट्रांसफ़र के लिए।',
          'T + 5 समयसीमा: मर्चेंट UPI, ATM विफल निकासी और PoS / ई-कॉमर्स लेन-देन के लिए।',
          'समयसीमा बीतने के बाद ₹100/दिन की दर से अनुमानित देरी मुआवज़ा गिना जाता है।',
        ],
        formula: 'अपेक्षित रिफंड = मूल राशि + मुआवज़ा (ब्याज नहीं जोड़ा जाता)',
      ),
      ManualTopic(
        heading: 'ब्याज विवरण ड्रॉपडाउन',
        steps: [
          'मूल राशि पर साधारण ब्याज (Simple Interest) और बढ़ते दैनिक बैलेंस पर चक्रवृद्धि ब्याज (Daily Compound) की तुलना करने के लिए कार्ड पर ब्याज ड्रॉपडाउन खोलें।',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'investments_suggestions',
    category: 'investments',
    title: '4. निवेश, मार्केट वॉच और सुझाव',
    summary: 'अलग पोर्टफोलियो ट्रैकिंग, लाइव पब्लिक भाव, CAS इम्पोर्ट और What-If योजना।',
    icon: Icons.trending_up_rounded,
    badge: 'निवेश',
    topics: [
      ManualTopic(
        heading: 'Portfolio, Market Watch और Suggestions',
        steps: [
          'होल्डिंग्स लिक्विड बैलेंस से अलग रहती हैं। Refresh से केवल मुफ़्त लाइव पब्लिक स्रोत के भाव अपडेट होते हैं।',
          'CAS होल्डिंग्स और ज़ूम करने योग्य ऐतिहासिक चार्ट सीधे Investment टैब में देखें।',
          'Suggestions में What-If कटौती सिम्युलेटर का उपयोग केवल शैक्षिक बजट योजना के रूप में करें।',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'tutorials_permissions',
    category: 'tutorials',
    title: '5. गाइडेड ट्यूटोरियल और अनुमतियाँ',
    summary: 'परमिशन-फ़र्स्ट क्रम, स्पॉटलाइट हाइलाइट, प्रति-पेज Skip और रीसेट।',
    icon: Icons.school_outlined,
    badge: 'गाइड',
    topics: [
      ManualTopic(
        heading: 'ट्यूटोरियल कैसे काम करते हैं',
        steps: [
          'किसी सक्रिय परमिशन प्रॉम्प्ट के दौरान ट्यूटोरियल कभी नहीं दिखता—अनुमति पूरी होने के बाद ही खुलता है।',
          'स्पॉटलाइट सक्रिय बटन/कार्ड को उजागर करता है और Next दबाने पर पिछला भाग फिर से डिम कर देता है।',
          'मुख्य टैब के साथ सभी सब-टैब (Budgets, Emergency, Refunds, Autopay, Lending & Borrowing, Safekeeping, Individuals, Market Watch, Analytical Graphs) पर भी अलग गाइड आते हैं।',
          'Skip केवल उसी पेज/सब-टैब का गाइड बंद करता है। सभी गाइड वापस चालू करने के लिए More → Tutorials में Reset all दबाएँ।',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'security_sync_troubleshooting',
    category: 'security',
    title: '6. गोपनीयता, सुरक्षा, क्लाउड सिंक और समस्या निवारण',
    summary: 'खाता अलगाव, OTP / Spam फ़ोल्डर जांच, Supabase सिंक और त्वरित समाधान।',
    icon: Icons.lock_outline_rounded,
    badge: 'सुरक्षा',
    topics: [
      ManualTopic(
        heading: 'OTP, सिंक और समस्या निवारण',
        steps: [
          'हर खाते का डेटा mymoney.db और सेटिंग्स में पूरी तरह अलग रहता है।',
          'ईमेल OTP सत्यापन के समय इनबॉक्स के साथ Spam / Junk फ़ोल्डर भी ज़रूर जांचें।',
          'क्लाउड सिंक (Supabase) अस्थायी रूप से रुकने पर ऐप अपने आप पीरियोडिक सिंक पर स्विच हो जाता है।',
          'हटाए गए लेन-देन के लिए More → Trash देखें और बैकअप या CA समीक्षा के लिए More → Export Data में सामान्य रिपोर्ट या CA रिपोर्ट (मनचाहा फ़ॉर्मैट व सेव लोकेशन) चुनें।',
          'Appearance Studio से Liquid Glass / Translucent (लिक्विड ग्लास / पारभासी) मोड चालू या बंद करें; यह सभी डैशबोर्ड लेआउट और Deep Emerald थीम के साथ स्मूथ फ़ॉलबैक देता है।',
        ],
      ),
    ],
  ),
];

const List<ManualSection> _marathiSections = [
  ManualSection(
    id: 'getting_started',
    category: 'navigation',
    title: '1. सुरुवात आणि नेव्हिगेशन',
    summary:
        'मुख्य टॅब, मोबाइल बॉटम बार लेबल्स आणि Analysis मधील एम्बेडेड टूल्स.',
    icon: Icons.explore_outlined,
    badge: 'मूलभूत',
    topics: [
      ManualTopic(
        heading: 'मुख्य टॅब आणि Analysis सब-टॅब',
        steps: [
          'Home / Overview: फक्त लिक्विड एकूण शिल्लक (Cash + Card + UPI), जलद कृती, बजेट व बचत उद्दिष्टे आणि अलीकडील व्यवहार.',
          'Transactions: शोध, फिल्टर, स्टेटमेंट इम्पोर्ट, बिल स्कॅन, कॅलेंडर व्ह्यू, डुप्लीकेट तपासणी आणि Undo.',
          'Analysis: Analytics, Budgets, Emergency, Refunds, Autopay, Lending & Borrowing, Safekeeping आणि Individuals हे सर्व मुख्य शेलमध्येच उघडतात.',
          'Investment: Portfolio, Market Watch आणि Analytical Graphs.',
          'Suggestions, News आणि More (भाषा, सुरक्षा, ट्यूटोरियल व ही वापरकर्ता पुस्तिका).',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'accounts_balances',
    category: 'balances',
    title: '2. खाती, व्यवहार आणि शिल्लक वेगळेपणा',
    summary: 'Cash, Card आणि UPI शिल्लक अचूक राहण्याचे मुख्य नियम.',
    icon: Icons.account_balance_wallet_outlined,
    badge: 'नियम',
    topics: [
      ManualTopic(
        heading: 'अकाउंटिंग नियम',
        steps: [
          'एकूण शिल्लक फक्त Cash + Card + UPI मोजते. गुंतवणूक नेहमी स्वतंत्र राहते.',
          'ट्रान्सफरमुळे उत्पन्न, खर्च किंवा एकूण शिल्लक बदलत नाही.',
          'गुंतवणूक BUY निवडलेल्या खात्यातून रक्कम कमी करते; SELL विक्रीची रक्कम खात्यात जमा करते.',
          'Emergency खर्चासाठी कारण आवश्यक असते व तो सामान्य बजेटपासून वेगळा ठेवला जातो.',
        ],
        formula: 'एकूण शिल्लक = Cash + Card + UPI',
      ),
    ],
  ),
  ManualSection(
    id: 'refunds_rbi',
    category: 'refunds',
    title: '3. परतावा आणि RBI संरक्षण मोड',
    summary: 'T + 1 विरुद्ध T + 5 मुदत, ₹100/दिवस भरपाई आणि व्याज तपशील.',
    icon: Icons.shield_outlined,
    badge: 'RBI 2026',
    topics: [
      ManualTopic(
        heading: 'Standard व RBI Protection मोड',
        steps: [
          'Analysis → Refunds मधून Standard Mode किंवा RBI Protection Mode (RBI/DPSS/2026-27/484) निवडा.',
          'T + 1 मुदत: P2P UPI, IMPS व Card-to-Card व्यवहारांसाठी.',
          'T + 5 मुदत: मर्चंट UPI, ATM अयशस्वी पैसे काढणे व PoS / ई-कॉमर्स व्यवहारांसाठी.',
          'मुदतीनंतर ₹100/दिवस दराने अंदाजित भरपाई मोजली जाते.',
        ],
        formula: 'अपेक्षित परतावा = मूळ रक्कम + भरपाई (व्याज जोडले जात नाही)',
      ),
      ManualTopic(
        heading: 'व्याज तपशील ड्रॉपडाउन',
        steps: [
          'मूळ रकमेवरील सरळ व्याज आणि वाढत्या दैनिक रकमेवरील चक्रवाढ व्याजाची तुलना करण्यासाठी कार्डवरील व्याज ड्रॉपडाउन उघडा.',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'investments_suggestions',
    category: 'investments',
    title: '4. गुंतवणूक, मार्केट वॉच आणि सूचना',
    summary: 'वेगळे पोर्टफोलिओ ट्रॅकिंग, थेट बाजारभाव, CAS इम्पोर्ट आणि What-If नियोजन.',
    icon: Icons.trending_up_rounded,
    badge: 'गुंतवणूक',
    topics: [
      ManualTopic(
        heading: 'Portfolio व Suggestions',
        steps: [
          'गुंतवणूक होल्डिंग्स लिक्विड शिलकेपासून वेगळ्या राहतात आणि फक्त मोफत सार्वजनिक स्रोतांचे थेट भाव वापरले जातात.',
          'Suggestions मधील What-If सिम्युलेटर फक्त शैक्षणिक बजेट मार्गदर्शनासाठी वापरा.',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'tutorials_permissions',
    category: 'tutorials',
    title: '5. मार्गदर्शक ट्यूटोरियल्स आणि परवानग्या',
    summary: 'परवानगी-प्रथम क्रम, स्पॉटलाइट हायलाइट, प्रत्येक पेजसाठी Skip व Reset all.',
    icon: Icons.school_outlined,
    badge: 'गाइड',
    topics: [
      ManualTopic(
        heading: 'मार्गदर्शक कसे काम करतात',
        steps: [
          'कोणतीही परवानगी विंडो सुरू असताना ट्यूटोरियल दिसत नाही; ती पूर्ण झाल्यावरच दिसते.',
          'स्पॉटलाइट सक्रिय घटक उजळ करतो व Next दाबल्यावर मागील घटक पुन्हा मंद करतो.',
          'Skip फक्त त्या पेज किंवा सब-टॅबचा गाइड बंद करतो. सर्व गाइड परत सुरू करण्यासाठी More → Tutorials मधून Reset all वापरा.',
        ],
      ),
    ],
  ),
  ManualSection(
    id: 'security_sync_troubleshooting',
    category: 'security',
    title: '6. गोपनीयता, सुरक्षा, क्लाउड सिंक आणि समस्या निवारण',
    summary: 'खाते अलगाव, OTP / Spam फोल्डर तपासणी, Supabase सिंक आणि उपाय.',
    icon: Icons.lock_outline_rounded,
    badge: 'सुरक्षा',
    topics: [
      ManualTopic(
        heading: 'OTP आणि सुरक्षितता',
        steps: [
          'प्रत्येक खात्याचा डेटा mymoney.db आणि सेटिंग्जमध्ये स्वतंत्र राहतो.',
          'ईमेल OTP पडताळणी करताना इनबॉक्ससोबत Spam / Junk फोल्डर देखील तपासा.',
          'हटवलेले व्यवहार More → Trash मधून परत मिळवा आणि बॅकअप किंवा CA पुनरावलोकनासाठी More → Export Data मधून नियमित अहवाल किंवा CA अहवाल (तुमच्या आवडीचे स्वरूप व सेव्ह लोकेशन) निवडा.',
          'Appearance Studio मधून Liquid Glass / Translucent (लिक्विड ग्लास / अर्धपारदर्शक) मोड चालू किंवा बंद करा; हे सर्व डॅशबोर्ड लेआउट व Deep Emerald थीमसह स्मूथ फॉलबॅक देते.',
        ],
      ),
    ],
  ),
];
