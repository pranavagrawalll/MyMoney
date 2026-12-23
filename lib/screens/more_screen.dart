import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';

class _MoreMenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _MoreMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}

class MoreScreen extends StatelessWidget {
  final ThemePalette palette;
  final UserAccount? currentAccount;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenFeedback;
  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenAssistant;
  final VoidCallback? onOpenSuggestions;
  final VoidCallback? onOpenNews;
  final VoidCallback? onOpenCardOffers;
  final VoidCallback? onOpenStudentOffers;
  final VoidCallback? onOpenStatementImport;
  final VoidCallback onOpenManageAccounts;
  final VoidCallback? onOpenCalculator;
  final VoidCallback? onOpenScanBill;
  final VoidCallback? onOpenCoinsWallet;
  final VoidCallback? onOpenHelpSupport;
  final VoidCallback? onOpenRefunds;
  final VoidCallback? onOpenAutopay;
  final VoidCallback? onOpenAutoDetect;
  final VoidCallback? onOpenWidgetSettings;
  final VoidCallback? onOpenBudget;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenHousehold;
  final VoidCallback? onOpenSmartRules;
  final VoidCallback? onOpenExportData;
  final VoidCallback? onOpenLanguage;
  final VoidCallback? onOpenPermissions;
  final VoidCallback? onOpenLiveMarkets;
  final VoidCallback? onOpenEmergency;
  final VoidCallback? onOpenCalendar;
  final VoidCallback onOpenTrash;
  final VoidCallback onOpenThemeSettings;
  final VoidCallback onConfirmExit;

  const MoreScreen({
    super.key,
    required this.palette,
    this.currentAccount,
    this.onOpenAccount,
    this.onOpenFeedback,
    this.onOpenTerms,
    this.onOpenAssistant,
    this.onOpenSuggestions,
    this.onOpenNews,
    this.onOpenCardOffers,
    this.onOpenStudentOffers,
    this.onOpenStatementImport,
    required this.onOpenManageAccounts,
    this.onOpenCalculator,
    this.onOpenScanBill,
    this.onOpenCoinsWallet,
    this.onOpenHelpSupport,
    this.onOpenRefunds,
    this.onOpenAutopay,
    this.onOpenAutoDetect,
    this.onOpenWidgetSettings,
    this.onOpenBudget,
    this.onOpenLending,
    this.onOpenHousehold,
    this.onOpenSmartRules,
    this.onOpenExportData,
    this.onOpenLanguage,
    this.onOpenPermissions,
    this.onOpenLiveMarkets,
    this.onOpenEmergency,
    this.onOpenCalendar,
    required this.onOpenTrash,
    required this.onOpenThemeSettings,
    required this.onConfirmExit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final account = currentAccount;
    final openHelpOrFeedback = onOpenFeedback ?? onOpenHelpSupport;

    final sections = <({String title, IconData icon, bool initiallyExpanded, List<_MoreMenuItem> items})>[
      if (onOpenLanguage != null || onOpenAccount != null)
        (
          title: 'Account & Quick Settings',
          icon: Icons.tune_rounded,
          initiallyExpanded: true,
          items: [
            if (onOpenLanguage != null)
              _MoreMenuItem(
                title: l10n.languageTitle,
                subtitle: 'English, हिन्दी (Hindi), मराठी (Marathi)',
                icon: Icons.translate_rounded,
                onTap: onOpenLanguage!,
              ),
            if (onOpenAccount != null)
              _MoreMenuItem(
                title: account == null
                    ? 'Account & Security'
                    : 'Account & Security • @${account.username}',
                subtitle: account == null
                    ? 'Profile, Passkey / Biometric lock & account switching'
                    : '${account.fullName} · Passkey / Biometric lock & 2FA',
                icon: Icons.manage_accounts_rounded,
                onTap: onOpenAccount!,
              ),
          ],
        ),
      (
        title: 'AI & Planning',
        icon: Icons.auto_awesome_rounded,
        initiallyExpanded: true,
        items: [
          if (onOpenAssistant != null)
            _MoreMenuItem(
              title: 'AI Finance Assistant',
              subtitle: 'Real-time streaming answers grounded in your records',
              icon: Icons.auto_awesome_outlined,
              onTap: onOpenAssistant!,
            ),
          if (onOpenSuggestions != null)
            _MoreMenuItem(
              title: 'Suggestions / Grow Money',
              subtitle: 'Personalized saving ideas, allocation planner & asset guides',
              icon: Icons.lightbulb_outline_rounded,
              onTap: onOpenSuggestions!,
            ),
          if (onOpenNews != null)
            _MoreMenuItem(
              title: 'Finance News',
              subtitle: 'Indian markets, policy updates, and fraud alerts',
              icon: Icons.newspaper_rounded,
              onTap: onOpenNews!,
            ),
        ],
      ),
      (
        title: 'Offers & Perks',
        icon: Icons.card_giftcard_rounded,
        initiallyExpanded: true,
        items: [
          if (onOpenCardOffers != null)
            _MoreMenuItem(
              title: 'Card Offers & Points',
              subtitle: 'Discounts, lounge access & reward redemption optimizer',
              icon: Icons.credit_score_rounded,
              onTap: onOpenCardOffers!,
            ),
          if (onOpenStudentOffers != null)
            _MoreMenuItem(
              title: 'Student Offers',
              subtitle: '79+ curated discounts for software, AI tools & cloud',
              icon: Icons.school_outlined,
              onTap: onOpenStudentOffers!,
            ),
        ],
      ),
      (
        title: 'Tools & Trackers',
        icon: Icons.handyman_outlined,
        initiallyExpanded: true,
        items: [
          if (onOpenBudget != null)
            _MoreMenuItem(
              title: 'Budget Planner',
              subtitle: 'Spending limits & emergency-excluded tracking',
              icon: Icons.account_balance_wallet_outlined,
              onTap: onOpenBudget!,
            ),
          if (onOpenLending != null)
            _MoreMenuItem(
              title: l10n.lendingTitle,
              subtitle: 'IOUs, custom reminders & loan calculator',
              icon: Icons.handshake_outlined,
              onTap: onOpenLending!,
            ),
          if (onOpenHousehold != null)
            _MoreMenuItem(
              title: l10n.householdTitle,
              subtitle: 'Shared family budgets & unlimited free bill splitting',
              icon: Icons.groups_outlined,
              onTap: onOpenHousehold!,
            ),
          if (onOpenSmartRules != null)
            _MoreMenuItem(
              title: l10n.smartRulesTitle,
              subtitle: 'UPI cleanup, smart matching rules & batch sorting',
              icon: Icons.auto_fix_high_rounded,
              onTap: onOpenSmartRules!,
            ),
          if (onOpenCalculator != null)
            _MoreMenuItem(
              title: 'Smart Calculator & FX',
              subtitle: 'Basic/Scientific, live currency rates, EMI, Loan, SIP, GST & split',
              icon: Icons.calculate_outlined,
              onTap: onOpenCalculator!,
            ),
          if (onOpenScanBill != null)
            _MoreMenuItem(
              title: 'Bill Scan',
              subtitle: 'Scan receipts to auto-fill expenses & earn coins',
              icon: Icons.document_scanner_outlined,
              onTap: onOpenScanBill!,
            ),
          if (onOpenCoinsWallet != null)
            _MoreMenuItem(
              title: 'Coins Wallet',
              subtitle: 'View earned rewards, scan streaks & reward history',
              icon: Icons.monetization_on_outlined,
              onTap: onOpenCoinsWallet!,
            ),
          if (onOpenRefunds != null)
            _MoreMenuItem(
              title: 'Duplicate Charges & Refunds',
              subtitle: 'Track duplicate debits, days held & opportunity interest',
              icon: Icons.receipt_long_outlined,
              onTap: onOpenRefunds!,
            ),
          if (onOpenAutopay != null)
            _MoreMenuItem(
              title: 'Autopay Reminders',
              subtitle: 'Manage recurring debits & minimum balance alerts',
              icon: Icons.notifications_active_outlined,
              onTap: onOpenAutopay!,
            ),
          if (onOpenLiveMarkets != null)
            _MoreMenuItem(
              title: 'Live Markets',
              subtitle: 'Gold, Silver, Copper benchmark, Scrap & stock charts',
              icon: Icons.show_chart_rounded,
              onTap: onOpenLiveMarkets!,
            ),
          if (onOpenEmergency != null)
            _MoreMenuItem(
              title: 'Emergency Payments',
              subtitle: 'Urgent expenses with mandatory reasons',
              icon: Icons.emergency_outlined,
              onTap: onOpenEmergency!,
            ),
          if (onOpenCalendar != null)
            _MoreMenuItem(
              title: 'Calendar View',
              subtitle: 'Inspect daily net movement and cashflows',
              icon: Icons.calendar_month_rounded,
              onTap: onOpenCalendar!,
            ),
        ],
      ),
      (
        title: 'Account & Data',
        icon: Icons.manage_accounts_outlined,
        initiallyExpanded: true,
        items: [
          _MoreMenuItem(
            title: 'Cards & Accounts',
            subtitle: 'Named Cash, Cards, and Bank/UPI accounts',
            icon: Icons.credit_card_rounded,
            onTap: onOpenManageAccounts,
          ),
          if (onOpenStatementImport != null)
            _MoreMenuItem(
              title: 'Import & Export',
              subtitle: 'Smart-sort CSV, Excel (.xlsx) or PDF statements',
              icon: Icons.upload_file_rounded,
              onTap: onOpenStatementImport!,
            ),
          if (onOpenExportData != null)
            _MoreMenuItem(
              title: l10n.exportDataTitle,
              subtitle: 'Custom PDF charts, Excel (.xlsx), CSV & backup file',
              icon: Icons.download_rounded,
              onTap: onOpenExportData!,
            ),
          if (onOpenPermissions != null)
            _MoreMenuItem(
              title: l10n.permissionsTitle,
              subtitle: 'Review Notifications, Camera, Location & device access',
              icon: Icons.security_rounded,
              onTap: onOpenPermissions!,
            ),
          if (onOpenAutoDetect != null)
            _MoreMenuItem(
              title: 'SMS & App Auto-Detect',
              subtitle: 'Configure Android SMS/notification listeners',
              icon: Icons.sms_outlined,
              onTap: onOpenAutoDetect!,
            ),
          if (onOpenWidgetSettings != null)
            _MoreMenuItem(
              title: 'Widgets & Quick Access',
              subtitle: 'Home screen widgets, themes, backgrounds & shortcuts',
              icon: Icons.widgets_outlined,
              onTap: onOpenWidgetSettings!,
            ),
          _MoreMenuItem(
            title: 'Trash & Recovery',
            subtitle: 'Restore or permanently erase deleted records',
            icon: Icons.delete_outline,
            onTap: onOpenTrash,
          ),
          _MoreMenuItem(
            title: 'Appearance & Themes',
            subtitle: 'Light, Dark, System modes and custom palettes',
            icon: Icons.palette_outlined,
            onTap: onOpenThemeSettings,
          ),
          if (openHelpOrFeedback != null)
            _MoreMenuItem(
              title: l10n.helpAndFeedback,
              subtitle: l10n.helpAndFeedbackSubtitle,
              icon: Icons.support_agent_outlined,
              onTap: openHelpOrFeedback,
            ),
          if (onOpenTerms != null)
            _MoreMenuItem(
              title: 'Legal & Risk Disclosure',
              subtitle: 'Beta notice, financial risk info & terms',
              icon: Icons.policy_outlined,
              onTap: onOpenTerms!,
            ),
          _MoreMenuItem(
            title: 'Exit MyMoney',
            subtitle: 'Close the app safely (data stays local)',
            icon: Icons.logout,
            onTap: onConfirmExit,
          ),
        ],
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
      children: [
        Text(
          l10n.navMore,
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: palette.accent,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Organized shortcuts to every MyMoney tool, offer, and setting.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        ...sections
            .where((s) => s.items.isNotEmpty)
            .toList()
            .asMap()
            .entries
            .map(
              (entry) => AnimatedEntrance(
                index: entry.key,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: palette.card,
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: theme.colorScheme.outline.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      initiallyExpanded: entry.value.initiallyExpanded,
                      leading: Icon(entry.value.icon, color: palette.accent),
                      title: Text(
                        entry.value.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.only(bottom: 6),
                      children: [
                        for (var i = 0; i < entry.value.items.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 62,
                              color: theme.dividerColor.withValues(alpha: 0.35),
                            ),
                          _buildTile(theme, entry.value.items[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'MyMoney • Educational Purpose Only',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTile(ThemeData theme, _MoreMenuItem item) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    leading: CircleAvatar(
      radius: 18,
      backgroundColor: palette.accent.withValues(alpha: 0.1),
      child: Icon(item.icon, color: palette.accent, size: 19),
    ),
    title: Text(
      item.title,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    ),
    subtitle: Text(
      item.subtitle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    onTap: item.onTap,
  );
}
