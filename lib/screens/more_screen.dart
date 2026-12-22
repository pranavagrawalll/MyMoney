import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';

class MoreScreen extends StatelessWidget {
  final ThemePalette palette;
  final UserAccount? currentAccount;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenFeedback;
  final VoidCallback? onOpenTerms;
  final VoidCallback? onOpenAssistant;
  final VoidCallback? onOpenNews;
  final VoidCallback? onOpenStatementImport;
  final VoidCallback onOpenManageAccounts;
  final VoidCallback? onOpenRefunds;
  final VoidCallback? onOpenAutopay;
  final VoidCallback? onOpenAutoDetect;
  final VoidCallback? onOpenBudget;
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
    this.onOpenNews,
    this.onOpenStatementImport,
    required this.onOpenManageAccounts,
    this.onOpenRefunds,
    this.onOpenAutopay,
    this.onOpenAutoDetect,
    this.onOpenBudget,
    this.onOpenEmergency,
    this.onOpenCalendar,
    required this.onOpenTrash,
    required this.onOpenThemeSettings,
    required this.onConfirmExit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final account = currentAccount;
    final items = [
      if (onOpenAccount != null)
        (
          title: account == null ? 'Account' : 'Account • @${account.username}',
          subtitle: account == null
              ? 'Manage profile, switch accounts, or log out'
              : '${account.fullName} · ${account.phoneVerified ? 'Phone verified' : 'Phone unverified'} · ${account.emailVerified ? 'Email verified' : 'Email unverified'}',
          icon: Icons.manage_accounts_rounded,
          onTap: onOpenAccount!,
        ),
      if (onOpenAssistant != null)
        (
          title: 'AI Finance Assistant',
          subtitle: 'Ask questions about your saved finance records',
          icon: Icons.auto_awesome_outlined,
          onTap: onOpenAssistant!,
        ),
      if (onOpenNews != null)
        (
          title: 'Finance News Feed',
          subtitle: 'Indian markets, policy updates, and fraud alerts',
          icon: Icons.newspaper_rounded,
          onTap: onOpenNews!,
        ),
      if (onOpenFeedback != null)
        (
          title: 'Feedback & Feature Requests',
          subtitle: 'Send a private report or suggestion to the developer',
          icon: Icons.feedback_outlined,
          onTap: onOpenFeedback!,
        ),
      if (onOpenTerms != null)
        (
          title: 'Terms & Risk Disclosure',
          subtitle: 'Beta notice, financial risk information, and terms',
          icon: Icons.policy_outlined,
          onTap: onOpenTerms!,
        ),
      (
        title: 'Cards & Accounts Manager',
        subtitle: 'Create & manage named Cash, Cards, and Bank/UPI accounts',
        icon: Icons.credit_card_rounded,
        onTap: onOpenManageAccounts,
      ),
      if (onOpenRefunds != null)
        (
          title: 'Refund Tracker & Interest',
          subtitle: 'Track blocked refunds, days held & opportunity interest',
          icon: Icons.receipt_long_outlined,
          onTap: onOpenRefunds!,
        ),
      if (onOpenAutopay != null)
        (
          title: 'Auto-Debit Alerts (Autopay)',
          subtitle: 'Manage recurring debits & minimum balance reminders',
          icon: Icons.notifications_active_outlined,
          onTap: onOpenAutopay!,
        ),
      if (onOpenAutoDetect != null)
        (
          title: 'SMS & Notification Auto-Detect',
          subtitle: 'Configure Android SMS/app listeners & detection rules',
          icon: Icons.sms_outlined,
          onTap: onOpenAutoDetect!,
        ),
      if (onOpenStatementImport != null)
        (
          title: 'Bank Statement Import & PDF Analysis',
          subtitle: 'Smart-sort CSV, Excel (.xlsx) or PDF statements & export reports',
          icon: Icons.upload_file_rounded,
          onTap: onOpenStatementImport!,
        ),
      if (onOpenBudget != null)
        (
          title: 'Budget Planner',
          subtitle: 'Create and monitor spending limits (emergency-excluded)',
          icon: Icons.account_balance_wallet_outlined,
          onTap: onOpenBudget!,
        ),
      if (onOpenEmergency != null)
        (
          title: 'Emergency Payments',
          subtitle: 'View & record urgent expenses with mandatory reasons',
          icon: Icons.emergency_outlined,
          onTap: onOpenEmergency!,
        ),
      if (onOpenCalendar != null)
        (
          title: 'Calendar View',
          subtitle: 'Inspect daily net movement and scheduled cashflows',
          icon: Icons.calendar_month_rounded,
          onTap: onOpenCalendar!,
        ),
      (
        title: 'Trash & Recovery',
        subtitle: 'Restore or permanently erase deleted records',
        icon: Icons.delete_outline,
        onTap: onOpenTrash,
      ),
      (
        title: 'Appearance & Themes',
        subtitle: 'Light, Dark, System modes and custom colour palettes',
        icon: Icons.palette_outlined,
        onTap: onOpenThemeSettings,
      ),
      (
        title: 'Exit MyMoney',
        subtitle: 'Close the application safely (data stays local)',
        icon: Icons.logout,
        onTap: onConfirmExit,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
      children: [
        Text(
          'More Tools',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: palette.accent,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Utilities, imports, budgets, and preferences.',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        ...items.asMap().entries.map(
          (entry) => AnimatedEntrance(
            index: entry.key,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: palette.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.colorScheme.outline.withValues(alpha: 0.35),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: palette.accent.withValues(alpha: 0.12),
                    child: Icon(
                      entry.value.icon,
                      color: palette.accent,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    entry.value.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    entry.value.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: entry.value.onTap,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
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
}
