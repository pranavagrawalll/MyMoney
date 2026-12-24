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
  final VoidCallback? onOpenGstTools;
  final VoidCallback? onOpenHelpSupport;
  final VoidCallback? onOpenRefunds;
  final VoidCallback? onOpenAutopay;
  final VoidCallback? onOpenAutoDetect;
  final VoidCallback? onOpenWidgetSettings;
  final VoidCallback? onOpenBudget;
  final VoidCallback? onOpenLending;
  final VoidCallback? onOpenSafekeeping;
  final VoidCallback? onOpenIndividuals;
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
    this.onOpenGstTools,
    this.onOpenHelpSupport,
    this.onOpenRefunds,
    this.onOpenAutopay,
    this.onOpenAutoDetect,
    this.onOpenWidgetSettings,
    this.onOpenBudget,
    this.onOpenLending,
    this.onOpenSafekeeping,
    this.onOpenIndividuals,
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

    final sections =
        <
          ({
            String title,
            IconData icon,
            bool initiallyExpanded,
            List<_MoreMenuItem> items,
          })
        >[
          if (onOpenLanguage != null || onOpenAccount != null)
            (
              title: l10n.sectionAccountQuickSettings,
              icon: Icons.tune_rounded,
              initiallyExpanded: true,
              items: [
                if (onOpenLanguage != null)
                  _MoreMenuItem(
                    title: l10n.languageTitle,
                    subtitle: l10n.languageListSubtitle,
                    icon: Icons.translate_rounded,
                    onTap: onOpenLanguage!,
                  ),
                if (onOpenAccount != null)
                  _MoreMenuItem(
                    title: account == null
                        ? l10n.accountSecurityTitle
                        : '${l10n.accountSecurityTitle} • @${account.username}',
                    subtitle: account == null
                        ? l10n.accountSecuritySubtitle
                        : '${account.fullName} · ${l10n.accountSecuritySubtitleUser}',
                    icon: Icons.manage_accounts_rounded,
                    onTap: onOpenAccount!,
                  ),
              ],
            ),
          (
            title: l10n.sectionAiPlanning,
            icon: Icons.auto_awesome_rounded,
            initiallyExpanded: true,
            items: [
              if (onOpenAssistant != null)
                _MoreMenuItem(
                  title: l10n.aiAssistantTitle,
                  subtitle: l10n.aiAssistantSubtitle,
                  icon: Icons.auto_awesome_outlined,
                  onTap: onOpenAssistant!,
                ),
              if (onOpenSuggestions != null)
                _MoreMenuItem(
                  title: l10n.suggestionsGrowTitle,
                  subtitle: l10n.suggestionsGrowSubtitle,
                  icon: Icons.lightbulb_outline_rounded,
                  onTap: onOpenSuggestions!,
                ),
              if (onOpenNews != null)
                _MoreMenuItem(
                  title: l10n.financeNewsTitle,
                  subtitle: l10n.financeNewsSubtitle,
                  icon: Icons.newspaper_rounded,
                  onTap: onOpenNews!,
                ),
            ],
          ),
          (
            title: l10n.sectionOffersPerks,
            icon: Icons.card_giftcard_rounded,
            initiallyExpanded: true,
            items: [
              if (onOpenCardOffers != null)
                _MoreMenuItem(
                  title: l10n.cardOffersTitle,
                  subtitle: l10n.cardOffersSubtitle,
                  icon: Icons.credit_score_rounded,
                  onTap: onOpenCardOffers!,
                ),
              if (onOpenStudentOffers != null)
                _MoreMenuItem(
                  title: l10n.studentOffersTitle,
                  subtitle: l10n.studentOffersSubtitle,
                  icon: Icons.school_outlined,
                  onTap: onOpenStudentOffers!,
                ),
            ],
          ),
          (
            title: l10n.sectionToolsTrackers,
            icon: Icons.handyman_outlined,
            initiallyExpanded: true,
            items: [
              if (onOpenBudget != null)
                _MoreMenuItem(
                  title: l10n.budgetPlannerTitle,
                  subtitle: l10n.budgetPlannerSubtitle,
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: onOpenBudget!,
                ),
              if (onOpenLending != null)
                _MoreMenuItem(
                  title: l10n.lendingTitle,
                  subtitle: l10n.lendingSubtitle,
                  icon: Icons.handshake_outlined,
                  onTap: onOpenLending!,
                ),
              if (onOpenSafekeeping != null)
                _MoreMenuItem(
                  title: l10n.safeKeepingTitle,
                  subtitle: l10n.safeKeepingSubtitle,
                  icon: Icons.lock_outline_rounded,
                  onTap: onOpenSafekeeping!,
                ),
              if (onOpenIndividuals != null)
                _MoreMenuItem(
                  title: l10n.individualsTitle,
                  subtitle: l10n.individualsSubtitle,
                  icon: Icons.people_outline_rounded,
                  onTap: onOpenIndividuals!,
                ),
              if (onOpenHousehold != null)
                _MoreMenuItem(
                  title: l10n.householdTitle,
                  subtitle: l10n.householdSubtitle,
                  icon: Icons.groups_outlined,
                  onTap: onOpenHousehold!,
                ),
              if (onOpenSmartRules != null)
                _MoreMenuItem(
                  title: l10n.smartRulesTitle,
                  subtitle: l10n.smartRulesSubtitle,
                  icon: Icons.auto_fix_high_rounded,
                  onTap: onOpenSmartRules!,
                ),
              if (onOpenCalculator != null)
                _MoreMenuItem(
                  title: l10n.smartCalculatorTitle,
                  subtitle: l10n.smartCalculatorSubtitle,
                  icon: Icons.calculate_outlined,
                  onTap: onOpenCalculator!,
                ),
              if (onOpenGstTools != null)
                _MoreMenuItem(
                  title: l10n.gstToolsTitle,
                  subtitle: l10n.gstToolsSubtitle,
                  icon: Icons.receipt_long_rounded,
                  onTap: onOpenGstTools!,
                )
              else if (onOpenScanBill != null)
                _MoreMenuItem(
                  title: l10n.billScanTitle,
                  subtitle: l10n.billScanSubtitle,
                  icon: Icons.document_scanner_outlined,
                  onTap: onOpenScanBill!,
                ),
              if (onOpenCoinsWallet != null && onOpenGstTools == null)
                _MoreMenuItem(
                  title: l10n.coinsWalletTitle,
                  subtitle: l10n.coinsWalletSubtitle,
                  icon: Icons.monetization_on_outlined,
                  onTap: onOpenCoinsWallet!,
                ),
              if (onOpenRefunds != null)
                _MoreMenuItem(
                  title: l10n.refundsTitle,
                  subtitle: l10n.refundsSubtitle,
                  icon: Icons.receipt_long_outlined,
                  onTap: onOpenRefunds!,
                ),
              if (onOpenAutopay != null)
                _MoreMenuItem(
                  title: l10n.autopayTitle,
                  subtitle: l10n.autopaySubtitle,
                  icon: Icons.notifications_active_outlined,
                  onTap: onOpenAutopay!,
                ),
              if (onOpenLiveMarkets != null)
                _MoreMenuItem(
                  title: l10n.liveMarketsTitle,
                  subtitle: l10n.liveMarketsSubtitle,
                  icon: Icons.show_chart_rounded,
                  onTap: onOpenLiveMarkets!,
                ),
              if (onOpenEmergency != null)
                _MoreMenuItem(
                  title: l10n.emergencyPaymentsTitle,
                  subtitle: l10n.emergencyPaymentsSubtitle,
                  icon: Icons.emergency_outlined,
                  onTap: onOpenEmergency!,
                ),
              if (onOpenCalendar != null)
                _MoreMenuItem(
                  title: l10n.calendarViewTitle,
                  subtitle: l10n.calendarViewSubtitle,
                  icon: Icons.calendar_month_rounded,
                  onTap: onOpenCalendar!,
                ),
            ],
          ),
          (
            title: l10n.sectionAccountData,
            icon: Icons.manage_accounts_outlined,
            initiallyExpanded: true,
            items: [
              _MoreMenuItem(
                title: l10n.cardsAccountsTitle,
                subtitle: l10n.cardsAccountsSubtitle,
                icon: Icons.credit_card_rounded,
                onTap: onOpenManageAccounts,
              ),
              if (onOpenStatementImport != null)
                _MoreMenuItem(
                  title: l10n.importExportTitle,
                  subtitle: l10n.importExportSubtitle,
                  icon: Icons.upload_file_rounded,
                  onTap: onOpenStatementImport!,
                ),
              if (onOpenExportData != null)
                _MoreMenuItem(
                  title: l10n.exportDataTitle,
                  subtitle: l10n.exportDataSubtitle,
                  icon: Icons.download_rounded,
                  onTap: onOpenExportData!,
                ),
              if (onOpenPermissions != null)
                _MoreMenuItem(
                  title: l10n.permissionsTitle,
                  subtitle: l10n.permissionsSubtitle,
                  icon: Icons.security_rounded,
                  onTap: onOpenPermissions!,
                ),
              if (onOpenAutoDetect != null)
                _MoreMenuItem(
                  title: l10n.smsAutoDetectTitle,
                  subtitle: l10n.smsAutoDetectSubtitle,
                  icon: Icons.sms_outlined,
                  onTap: onOpenAutoDetect!,
                ),
              if (onOpenWidgetSettings != null)
                _MoreMenuItem(
                  title: l10n.widgetsQuickAccessTitle,
                  subtitle: l10n.widgetsQuickAccessSubtitle,
                  icon: Icons.widgets_outlined,
                  onTap: onOpenWidgetSettings!,
                ),
              _MoreMenuItem(
                title: l10n.trashRecoveryTitle,
                subtitle: l10n.trashRecoverySubtitle,
                icon: Icons.delete_outline,
                onTap: onOpenTrash,
              ),
              _MoreMenuItem(
                title: l10n.appearanceThemesTitle,
                subtitle: l10n.appearanceThemesSubtitle,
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
                  title: l10n.legalRiskTitle,
                  subtitle: l10n.legalRiskSubtitle,
                  icon: Icons.policy_outlined,
                  onTap: onOpenTerms!,
                ),
              _MoreMenuItem(
                title: l10n.exitAppTitle,
                subtitle: l10n.exitAppSubtitle,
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
          l10n.moreSubtitle,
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
            l10n.moreFooter,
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
      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    onTap: item.onTap,
  );
}
