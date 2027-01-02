import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/screens/launcher_view_screen.dart'
    show computeBalancedGridColumns;
import 'package:mymoney/screens/user_manual_screen.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';
import 'package:mymoney/widgets/app_animations.dart';
import 'package:mymoney/widgets/page_tutorial_overlay.dart';

class _MoreMenuItem {
  final Key? key;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _MoreMenuItem({
    this.key,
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
  final VoidCallback? onOpenHousehold;
  final VoidCallback? onOpenSmartRules;
  final VoidCallback? onOpenExportData;
  final VoidCallback? onOpenLanguage;
  final VoidCallback? onOpenPermissions;
  final VoidCallback? onOpenLiveMarkets;
  final VoidCallback? onOpenEmergency;
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onOpenUserManual;
  final VoidCallback onOpenTrash;
  final VoidCallback onOpenThemeSettings;
  final VoidCallback onConfirmExit;
  @visibleForTesting
  final bool? isWebOverride;

  bool get _isWeb => isWebOverride ?? kIsWeb;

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
    this.onOpenHousehold,
    this.onOpenSmartRules,
    this.onOpenExportData,
    this.onOpenLanguage,
    this.onOpenPermissions,
    this.onOpenLiveMarkets,
    this.onOpenEmergency,
    this.onOpenCalendar,
    this.onOpenUserManual,
    required this.onOpenTrash,
    required this.onOpenThemeSettings,
    required this.onConfirmExit,
    this.isWebOverride,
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
              if (!_isWeb && onOpenPermissions != null)
                _MoreMenuItem(
                  title: l10n.permissionsTitle,
                  subtitle: l10n.permissionsSubtitle,
                  icon: Icons.security_rounded,
                  onTap: onOpenPermissions!,
                ),
              if (!_isWeb && onOpenAutoDetect != null)
                _MoreMenuItem(
                  title: l10n.smsAutoDetectTitle,
                  subtitle: l10n.smsAutoDetectSubtitle,
                  icon: Icons.sms_outlined,
                  onTap: onOpenAutoDetect!,
                ),
              if (!_isWeb && onOpenWidgetSettings != null)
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
              _MoreMenuItem(
                key: const ValueKey('more_user_manual_tile'),
                title: l10n.userManualTitle,
                subtitle: l10n.userManualSubtitle,
                icon: Icons.menu_book_outlined,
                onTap: onOpenUserManual ??
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => UserManualScreen(palette: palette),
                        ),
                      );
                    },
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
        _buildTutorialsToggleCard(context, theme),
        const SizedBox(height: 12),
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
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(18),
                    tintColor: palette.card,
                    accentColor: palette.accent,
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
                      childrenPadding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
                      children: [
                        _buildIconGrid(
                          context,
                          theme,
                          entry.value.items,
                        ),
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

  Widget _buildTutorialsToggleCard(BuildContext context, ThemeData theme) {
    final prefs = TutorialPreferences.instance;
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        final enabled = prefs.isGlobalEnabled;
        final dismissed = prefs.dismissedCount;
        final subtitle = !enabled
            ? 'Off globally — turn on to show page guides again'
            : dismissed == 0
            ? 'On — guided tips active across all pages'
            : 'On — $dismissed ${dismissed == 1 ? 'page' : 'pages'} skipped';

        return TutorialAnchor(
          id: 'more.tutorials',
          child: LiquidGlassSurface(
            key: const ValueKey('more_tutorials_card'),
            borderRadius: BorderRadius.circular(18),
            tintColor: palette.card,
            accentColor: palette.accent,
            child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.school_outlined,
                        size: 20,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tutorials',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      key: const ValueKey('more_tutorials_toggle'),
                      value: enabled,
                      onChanged: (value) async {
                        await prefs.setGlobalEnabled(value);
                        CloudSyncService.instance.notifyLocalChange();
                      },
                    ),
                  ],
                ),
                if (dismissed > 0 || !enabled) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('more_tutorials_reset_button'),
                      onPressed: () async {
                        await prefs.resetAllPages();
                        CloudSyncService.instance.notifyLocalChange();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Reset all page tutorials'),
                      style: TextButton.styleFrom(
                        foregroundColor: palette.accent,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildIconGrid(
    BuildContext context,
    ThemeData theme,
    List<_MoreMenuItem> items,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    final iconFg = isDark
        ? Color.lerp(palette.accent, Colors.white, 0.42)!
        : palette.accent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final textScale = MediaQuery.of(context).textScaler.scale(1.0);
        final viewport = MediaQuery.sizeOf(context);
        final aspectRatio = viewport.height > 0
            ? viewport.width / viewport.height
            : 1.0;
        final cols = computeBalancedGridColumns(
          width: width,
          itemCount: items.length,
          textScale: textScale,
          aspectRatio: aspectRatio,
          compactCols: 2,
          mediumCols: 3,
          wideMaxCols: 4,
        );
        const spacing = 10.0;
        final tileWidth =
            ((width - spacing * (cols - 1)) / cols).clamp(110.0, 600.0);
        final tileMinHeight = (textScale > 1.25 ? 124.0 : 108.0);

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: tileMinHeight),
                  child: Material(
                    color: theme.colorScheme.surface.withValues(
                      alpha: isDark ? 0.45 : 0.72,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      key: item.key,
                      borderRadius: BorderRadius.circular(16),
                      onTap: item.onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theme.colorScheme.outline.withValues(
                              alpha: 0.22,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: palette.accent.withValues(
                                  alpha: isDark ? 0.22 : 0.10,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                item.icon,
                                color: iconFg,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                height: 1.18,
                              ),
                            ),
                            if (item.subtitle.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
