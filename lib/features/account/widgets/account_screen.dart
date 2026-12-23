import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mymoney/l10n/app_localizations.dart';
import 'package:mymoney/features/account/widgets/account_actions.dart';
import 'package:mymoney/features/auth/models/age_calculator.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/phone_link_dialog.dart';
import 'package:mymoney/features/auth/widgets/change_password_screen.dart';
import 'package:mymoney/features/auth/widgets/reverse_whatsapp_verification_dialog.dart';
import 'package:mymoney/features/auth/widgets/totp_setup_dialog.dart';
import 'package:mymoney/features/auth/widgets/welcome_auth_screen.dart';
import 'package:mymoney/features/config/app_remote_config.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/screens/feedback_screen.dart';
import 'package:mymoney/screens/terms_and_conditions_screen.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/theme/app_theme.dart';

/// Account profile, verification badges, multi-account switcher,
/// `Add another account`, and `Log out` view.
class AccountScreen extends StatefulWidget {
  final AuthService authService;
  final ThemePalette palette;
  final OtpDeliveryGateway? otpGateway;
  final VoidCallback? onOpenFeedback;
  final VoidCallback? onOpenTerms;

  const AccountScreen({
    super.key,
    required this.authService,
    required this.palette,
    this.otpGateway,
    this.onOpenFeedback,
    this.onOpenTerms,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  CloudSyncConfig _syncConfig = const CloudSyncConfig();
  TotpFactor? _totpFactor;
  bool _totpLoading = true;
  bool _autoSyncSaving = false;
  bool _profileSettingsSyncSaving = false;
  bool _newsPreferenceSaving = false;
  bool _newsEnabled = false;
  bool _appLockBusy = false;

  @override
  void initState() {
    super.initState();
    widget.authService.addListener(_onAuthChanged);
    CloudSyncService.instance.addListener(_onSyncChanged);
    AppRemoteConfig.instance.addListener(_onSyncChanged);
    FinanceNewsPreferences.instance.addListener(_onNewsPreferenceChanged);
    AppLockService.instance.addListener(_onSyncChanged);
    _loadSyncConfig();
    _loadNewsPreference();
    _loadTotp();
    unawaited(
      AppLockService.instance.load(
        accountId: widget.authService.currentAccount?.id,
      ),
    );
  }

  @override
  void dispose() {
    widget.authService.removeListener(_onAuthChanged);
    CloudSyncService.instance.removeListener(_onSyncChanged);
    AppRemoteConfig.instance.removeListener(_onSyncChanged);
    FinanceNewsPreferences.instance.removeListener(_onNewsPreferenceChanged);
    AppLockService.instance.removeListener(_onSyncChanged);
    super.dispose();
  }

  void _onSyncChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadSyncConfig() async {
    final cfg = await CloudSyncConfig.load();
    await CloudSyncService.instance.countPendingRecords();
    if (mounted) setState(() => _syncConfig = cfg);
  }

  void _onNewsPreferenceChanged() {
    if (mounted) {
      setState(() => _newsEnabled = FinanceNewsPreferences.instance.enabled);
    }
  }

  Future<void> _loadNewsPreference() async {
    final accountId = widget.authService.currentAccount?.id;
    await FinanceNewsPreferences.instance.load(accountId: accountId);
    if (mounted) {
      setState(() => _newsEnabled = FinanceNewsPreferences.instance.enabled);
    }
  }

  Future<void> _setNewsEnabled(bool enabled) async {
    final account = widget.authService.currentAccount;
    if (account == null) return;
    setState(() => _newsPreferenceSaving = true);
    try {
      await FinanceNewsPreferences.instance.setEnabled(
        enabled,
        accountId: account.id,
      );
      if (_syncConfig.profileSettingsSyncEnabled &&
          AppRemoteConfig.instance.cloudSyncEnabled) {
        final synced = await CloudSyncService.instance.syncProfileSettings(
          account: account,
        );
        if (!synced && mounted && _syncConfig.hasSupabase) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).settingsSavedCloudSyncUnavailable,
              ),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).couldNotUpdateNewsSettings,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _newsPreferenceSaving = false);
    }
  }

  Future<void> _setProfileSettingsSync(bool enabled) async {
    final account = widget.authService.currentAccount;
    setState(() => _profileSettingsSyncSaving = true);
    try {
      final updated = _syncConfig.copyWith(profileSettingsSyncEnabled: enabled);
      await updated.save();
      if (!mounted) return;
      setState(() => _syncConfig = updated);
      if (enabled && account != null) {
        final synced = await CloudSyncService.instance.syncProfileSettings(
          account: account,
        );
        if (!synced && mounted && updated.hasSupabase) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).cloudProfileSyncUnavailable,
              ),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).couldNotUpdateProfileSync,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _profileSettingsSyncSaving = false);
    }
  }

  Future<void> _loadTotp() async {
    try {
      final factors = await widget.authService.listTotpFactors();
      if (mounted) {
        setState(() {
          _totpFactor = factors
              .where((factor) => factor.isVerified)
              .firstOrNull;
          _totpLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _totpLoading = false);
    }
  }

  Future<void> _toggleAppLock(bool enabled) async {
    if (_appLockBusy) return;
    setState(() => _appLockBusy = true);
    final accountId = widget.authService.currentAccount?.id;
    final res = enabled
        ? await AppLockService.instance.enable(accountId: accountId)
        : await AppLockService.instance.disable(accountId: accountId);
    if (!mounted) return;
    setState(() => _appLockBusy = false);
    if (!res.success && res.message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.message!)));
    }
  }

  Future<void> _toggleTotp(bool enabled) async {
    if (enabled) {
      final didEnable = await showTotpSetupDialog(
        context: context,
        authService: widget.authService,
      );
      if (didEnable) await _loadTotp();
      return;
    }
    final factor = _totpFactor;
    if (factor == null) return;
    try {
      await widget.authService.unenrollTotp(factor.id);
      if (mounted) setState(() => _totpFactor = null);
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on SupabaseAuthRequestException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openEditProfile(UserAccount account) async {
    try {
      final draft = await showDialog<_ProfileEditDraft>(
        context: context,
        builder: (_) => _EditProfileDialog(account: account),
      );

      if (!mounted || draft == null) return;
      if (widget.authService.currentAccount?.id != account.id) return;

      await widget.authService.updateProfile(
        fullName: draft.fullName,
        dateOfBirth: draft.dateOfBirth,
        occupation: draft.occupation,
        email: draft.email,
        phoneNumber: draft.phoneNumber,
        clearPhone: draft.clearPhone,
        bioOrNotes: draft.bioOrNotes,
      );
      if (!mounted) return;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).couldNotSaveProfile(error.toString()),
          ),
        ),
      );
    }
  }

  Future<void> _verifyEmail(UserAccount account) async {
    OtpVerificationResult? captured;
    final verified = await launchPhoneOrEmailOtpScreen(
      context: context,
      account: account,
      mode: OtpChannelMode.verifyEmail,
      gateway: widget.otpGateway,
      onVerifiedResult: (res) => captured = res,
    );
    if (!mounted || !verified) return;
    await widget.authService.markEmailVerified(
      cloudUserId: captured?.cloudUserId,
      accessToken: captured?.accessToken,
      refreshToken: captured?.refreshToken,
    );
  }

  Future<void> _verifyOrLinkPhone(UserAccount account) async {
    if (!account.hasPhone) {
      await showPhoneLinkingPrompt(
        context: context,
        authService: widget.authService,
        otpGateway: widget.otpGateway,
      );
      return;
    }
    final verified = await showReverseWhatsAppVerificationDialog(
      context: context,
      authService: widget.authService,
      phoneE164: account.e164Phone,
    );
    if (!mounted || !verified) return;
    await widget.authService.markPhoneVerified();
  }

  void _openFeedback(UserAccount account) {
    final callback = widget.onOpenFeedback;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            FeedbackScreen(account: account, palette: widget.palette),
      ),
    );
  }

  void _openTerms() {
    final callback = widget.onOpenTerms;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TermsAndConditionsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.authService.currentAccount;
    final theme = Theme.of(context);
    final palette = widget.palette;

    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).accountTitle)),
        body: Center(
          child: Text(AppLocalizations.of(context).noActiveAccountSignedIn),
        ),
      );
    }

    final signedIn = widget.authService.signedInAccounts;
    final dobText = account.dateOfBirth == null
        ? AppLocalizations.of(context).notSetLabel
        : '${account.dateOfBirth!.day.toString().padLeft(2, '0')}/${account.dateOfBirth!.month.toString().padLeft(2, '0')}/${account.dateOfBirth!.year}';

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(AppLocalizations.of(context).accountTitle),
        actions: [
          TextButton.icon(
            onPressed: () => _openEditProfile(account),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(AppLocalizations.of(context).editProfileLabel),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          // Header Card: Avatar, Full Name, @username, Verification Badges
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.30),
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: palette.accent,
                  child: Text(
                    account.initials,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  account.fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@${account.username}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _verificationChip(
                      label: account.phoneVerified
                          ? AppLocalizations.of(context).phoneVerified
                          : (account.hasPhone
                                ? AppLocalizations.of(context).verifyPhone
                                : AppLocalizations.of(context).linkPhone),
                      verified: account.phoneVerified,
                      icon: Icons.phone_android_rounded,
                      onTap: account.phoneVerified
                          ? null
                          : () => _verifyOrLinkPhone(account),
                    ),
                    _verificationChip(
                      label: account.emailVerified
                          ? AppLocalizations.of(context).emailVerified
                          : AppLocalizations.of(context).verifyEmail,
                      verified: account.emailVerified,
                      icon: Icons.mark_email_read_outlined,
                      onTap: account.emailVerified
                          ? null
                          : () => _verifyEmail(account),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Personal Profile Details Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).personalProfileUpper,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow(
                  Icons.badge_outlined,
                  AppLocalizations.of(context).fullNameLabel,
                  account.fullName,
                ),
                _detailRow(
                  Icons.cake_outlined,
                  AppLocalizations.of(context).ageLabel,
                  account.age != null
                      ? AppLocalizations.of(context)
                            .accountAgeYears(account.age!)
                      : AppLocalizations.of(context).notSetLabel,
                ),
                _detailRow(
                  Icons.calendar_today_outlined,
                  AppLocalizations.of(context).dateOfBirthLabel,
                  dobText,
                ),
                _detailRow(
                  Icons.work_outline_rounded,
                  AppLocalizations.of(context).occupationLabel,
                  account.occupation,
                ),
                _detailRow(
                  Icons.mail_outline_rounded,
                  AppLocalizations.of(context).emailIdLabel,
                  account.email,
                ),
                _detailRow(
                  Icons.phone_outlined,
                  AppLocalizations.of(context).phoneNumberOptional,
                  account.hasPhone
                      ? account.formattedPhone
                      : AppLocalizations.of(context).notLinkedLabel,
                ),
                if (account.bioOrNotes != null &&
                    account.bioOrNotes!.isNotEmpty)
                  _detailRow(
                    Icons.notes_rounded,
                    AppLocalizations.of(context).goalNotesOptional,
                    account.bioOrNotes!,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: SwitchListTile.adaptive(
              key: const ValueKey('totp_security_toggle'),
              secondary: const Icon(Icons.security_rounded),
              title: Text(AppLocalizations.of(context).authenticatorAppLabel),
              subtitle: Text(
                _totpLoading
                    ? AppLocalizations.of(context).checkingSecuritySettings
                    : (_totpFactor == null
                          ? AppLocalizations.of(context)
                                .optionalTwoFactorAuthentication
                          : AppLocalizations.of(context)
                                .authenticatorAppEnabledDescription),
              ),
              value: _totpFactor != null,
              onChanged: _totpLoading ? null : _toggleTotp,
            ),
          ),

          const SizedBox(height: 10),
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: SwitchListTile.adaptive(
              key: const ValueKey('app_lock_security_toggle'),
              secondary: const Icon(Icons.fingerprint_rounded),
              title: Text(AppLocalizations.of(context).appLockPasskeyLabel),
              subtitle: Text(
                AppLockService.instance.isEnabled
                    ? AppLocalizations.of(context).appLockEnabledDescription
                    : (AppLockService.instance.isSupported
                          ? AppLocalizations.of(context)
                                .appLockEnableDescription
                          : AppLocalizations.of(context)
                                .appLockSupportedDescription),
              ),
              value: AppLockService.instance.isEnabled,
              onChanged: _appLockBusy ? null : _toggleAppLock,
            ),
          ),

          const SizedBox(height: 10),
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: ListTile(
              key: const ValueKey('change_password_tile'),
              leading: const Icon(Icons.password_rounded),
              title: Text(AppLocalizations.of(context).changePasswordLabel),
              subtitle: Text(
                AppLocalizations.of(context).changePasswordSubtitle,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        ChangePasswordScreen(authService: widget.authService),
                  ),
                );
              },
            ),
          ),

          if (signedIn.length > 1) ...[
            const SizedBox(height: 16),
            Material(
              color: palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.25),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).switchAccountUpper,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...signedIn.map((item) {
                      final isCurrent = item.id == account.id;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: isCurrent
                              ? palette.accent
                              : palette.accent.withValues(alpha: 0.14),
                          child: Text(
                            item.initials,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCurrent
                                  ? theme.colorScheme.onPrimary
                                  : palette.accent,
                            ),
                          ),
                        ),
                        title: Text(
                          item.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('@${item.username}'),
                        trailing: isCurrent
                            ? Chip(
                                label: Text(
                                  AppLocalizations.of(context).activeLabel,
                                ),
                                backgroundColor: palette.accent.withValues(
                                  alpha: 0.14,
                                ),
                              )
                            : const Icon(Icons.swap_horiz_rounded),
                        onTap: isCurrent
                            ? null
                            : () async {
                                final switched =
                                    await showSwitchAccountPasswordDialog(
                                      context: context,
                                      authService: widget.authService,
                                      targetAccountId: item.id,
                                      targetUsername: item.username,
                                    );
                                if (switched && context.mounted) {
                                  await Navigator.of(context).maybePop();
                                }
                              },
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Cloud Sync Card (macOS, Android, Web) — user-facing controls only
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: palette.accent.withValues(alpha: 0.14),
                        child: Icon(
                          Icons.cloud_sync_rounded,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).cloudSyncTitle,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              !AppRemoteConfig.instance.cloudSyncEnabled
                                  ? AppLocalizations.of(context)
                                        .cloudSyncDisabledByAdminDescription
                                  : CloudSyncService
                                            .instance
                                            .lastStatusMessage ??
                                        (!_syncConfig.hasSupabase
                                            ? AppLocalizations.of(context)
                                                  .cloudSyncLocalStandby
                                            : (!account.emailVerified
                                                  ? AppLocalizations.of(context)
                                                        .verifyEmailForCloudSync
                                                  : (CloudSyncService
                                                                .instance
                                                                .pendingCount >
                                                            0
                                                        ? AppLocalizations.of(
                                                            context,
                                                          ).cloudChangesReadyToSync(
                                                            CloudSyncService
                                                                .instance
                                                                .pendingCount,
                                                          )
                                                        : AppLocalizations.of(
                                                            context,
                                                          ).cloudSyncReadyAcrossDevices))),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('account_sync_now_btn'),
                          onPressed:
                              !AppRemoteConfig.instance.cloudSyncEnabled ||
                                  CloudSyncService.instance.isSyncing
                              ? null
                              : () async {
                                  final result = await CloudSyncService.instance
                                      .syncNow(account: account);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        result.success
                                            ? AppLocalizations.of(context)
                                                  .cloudSyncComplete
                                            : result.message,
                                      ),
                                    ),
                                  );
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          icon: CloudSyncService.instance.isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 17),
                          label: Text(
                            !AppRemoteConfig.instance.cloudSyncEnabled
                                ? AppLocalizations.of(context)
                                      .disabledByAdminLabel
                                : CloudSyncService.instance.isSyncing
                                ? AppLocalizations.of(context).syncingLabel
                                : AppLocalizations.of(context).syncNowLabel,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    key: const ValueKey('account_auto_sync_switch'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    secondary: _autoSyncSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    title: Text(
                      AppLocalizations.of(context).autoSyncWhenOnline,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: _syncConfig.autoSyncEnabled,
                    onChanged: _autoSyncSaving
                        ? null
                        : (enabled) async {
                            setState(() => _autoSyncSaving = true);
                            try {
                              final updated = _syncConfig.copyWith(
                                autoSyncEnabled: enabled,
                              );
                              await updated.save();
                              if (!mounted) return;
                              setState(() => _syncConfig = updated);
                            } catch (_) {
                              if (!mounted || !context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppLocalizations.of(context)
                                        .couldNotUpdateAutoSync,
                                  ),
                                ),
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _autoSyncSaving = false);
                              }
                            }
                          },
                  ),
                  SwitchListTile.adaptive(
                    key: const ValueKey('account_profile_settings_sync_switch'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      AppLocalizations.of(context).syncProfileSettingsLabel,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      AppLocalizations.of(context).syncProfileSettingsSubtitle,
                    ),
                    value: _syncConfig.profileSettingsSyncEnabled,
                    onChanged: _profileSettingsSyncSaving
                        ? null
                        : _setProfileSettingsSync,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            AppLocalizations.of(context).settingsFeaturesUpper,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: palette.card,
            child: SwitchListTile.adaptive(
              key: const ValueKey('account_finance_news_switch'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              secondary: _newsPreferenceSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.newspaper_rounded),
              title: Text(AppLocalizations.of(context).financeNewsFeedLabel),
              subtitle: Text(
                AppLocalizations.of(context).financeNewsFeedSubtitle,
              ),
              value: _newsEnabled,
              onChanged: _newsPreferenceSaving ? null : _setNewsEnabled,
            ),
          ),

          const SizedBox(height: 14),

          ...[
            Text(
              AppLocalizations.of(context).helpLegalUpper,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              color: palette.card,
              child: ListTile(
                key: const ValueKey('account_feedback_tile'),
                leading: const Icon(Icons.feedback_outlined),
                title: Text(
                  AppLocalizations.of(context).feedbackFeatureRequests,
                ),
                subtitle: Text(
                  AppLocalizations.of(context).feedbackFeatureRequestsSubtitle,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _openFeedback(account),
              ),
            ),
            Card(
              color: palette.card,
              child: ListTile(
                key: const ValueKey('account_terms_tile'),
                leading: const Icon(Icons.policy_outlined),
                title: Text(AppLocalizations.of(context).termsRiskDisclosure),
                subtitle: Text(
                  AppLocalizations.of(context).termsRiskDisclosureSubtitle,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openTerms,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Required Sub-Option 1: Add another account
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.25),
              ),
            ),
            child: ListTile(
              key: const ValueKey('account_add_another_tile'),
              leading: CircleAvatar(
                backgroundColor: palette.accent.withValues(alpha: 0.14),
                child: Icon(Icons.group_add_rounded, color: palette.accent),
              ),
              title: Text(
                AppLocalizations.of(context).addAnotherAccount,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                AppLocalizations.of(context).addAnotherAccountSubtitle,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final added = await showAddAnotherAccountChooser(
                  context: context,
                  authService: widget.authService,
                  otpGateway: widget.otpGateway,
                );
                if (added && context.mounted) {
                  await Navigator.of(context).maybePop();
                }
              },
            ),
          ),

          const SizedBox(height: 10),

          // Required Sub-Option 2: Log out
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: const Color(0xFFEF4444).withValues(alpha: 0.35),
              ),
            ),
            child: ListTile(
              key: const ValueKey('account_logout_tile'),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(Icons.logout_rounded, color: Color(0xFFB91C1C)),
              ),
              title: Text(
                AppLocalizations.of(context).logOutLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB91C1C),
                ),
              ),
              subtitle: Text(AppLocalizations.of(context).logOutSubtitle),
              onTap: () async {
                final loggedOut = await confirmAndLogOut(
                  context: context,
                  authService: widget.authService,
                );
                if (loggedOut && context.mounted) {
                  await Navigator.of(context).maybePop();
                }
              },
            ),
          ),

          const SizedBox(height: 10),

          // Required Sub-Option 3: Delete Account (password + explicit confirmation)
          Card(
            color: palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: const Color(0xFFB91C1C).withValues(alpha: 0.45),
              ),
            ),
            child: ListTile(
              key: const ValueKey('account_delete_tile'),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(
                  Icons.delete_forever_rounded,
                  color: Color(0xFF991B1B),
                ),
              ),
              title: Text(
                AppLocalizations.of(context).deleteAccountLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF991B1B),
                ),
              ),
              subtitle: Text(
                AppLocalizations.of(context).deleteAccountSubtitle,
              ),
              onTap: () async {
                try {
                  final deleted = await confirmAndDeleteAccount(
                    context: context,
                    authService: widget.authService,
                  );
                  if (!mounted || !context.mounted || !deleted) return;
                  final authService = widget.authService;
                  final loginRoute = MaterialPageRoute<void>(
                    builder: (_) => WelcomeAuthScreen(
                      authService: authService,
                      initialMode: AuthInitialMode.login,
                    ),
                  );
                  unawaited(
                    Navigator.of(
                      context,
                      rootNavigator: true,
                    ).pushAndRemoveUntil<void>(loginRoute, (_) => false),
                  );
                  await Future<void>.delayed(
                    loginRoute.transitionDuration +
                        const Duration(milliseconds: 50),
                  );
                  authService.notifyAuthListeners();
                } on AuthException catch (error) {
                  if (!mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(error.message)));
                } catch (_) {
                  if (!mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context).couldNotDeleteAccount,
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _verificationChip({
    required String label,
    required bool verified,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final bg = verified
        ? const Color(0xFF16A34A).withValues(alpha: 0.14)
        : const Color(0xFFF59E0B).withValues(alpha: 0.16);
    final fg = verified ? const Color(0xFF15803D) : const Color(0xFFB45309);
    return ActionChip(
      avatar: Icon(
        verified ? Icons.verified_rounded : icon,
        size: 16,
        color: fg,
      ),
      backgroundColor: bg,
      label: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
      onPressed: onTap ?? () {},
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: widget.palette.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEditDraft {
  const _ProfileEditDraft({
    required this.fullName,
    required this.dateOfBirth,
    required this.occupation,
    required this.email,
    required this.phoneNumber,
    required this.clearPhone,
    required this.bioOrNotes,
  });

  final String fullName;
  final DateTime? dateOfBirth;
  final String occupation;
  final String email;
  final String? phoneNumber;
  final bool clearPhone;
  final String? bioOrNotes;
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.account});

  final UserAccount account;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _occupationCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _bioCtrl;
  DateTime? _dateOfBirth;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _fullNameCtrl = TextEditingController(text: account.fullName);
    _ageCtrl = TextEditingController(text: account.age?.toString() ?? '');
    _occupationCtrl = TextEditingController(text: account.occupation);
    _emailCtrl = TextEditingController(text: account.email);
    _phoneCtrl = TextEditingController(text: account.phoneNumber ?? '');
    _bioCtrl = TextEditingController(text: account.bioOrNotes ?? '');
    _dateOfBirth = account.dateOfBirth;
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _ageCtrl.dispose();
    _occupationCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _dateOfBirth = picked;
      _ageCtrl.text = calculateAge(picked)?.toString() ?? '';
    });
  }

  void _save() {
    final phone = _phoneCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
    Navigator.of(context).pop(
      _ProfileEditDraft(
        fullName: _fullNameCtrl.text,
        dateOfBirth: _dateOfBirth,
        occupation: _occupationCtrl.text,
        email: _emailCtrl.text,
        phoneNumber: phone.isEmpty ? null : _phoneCtrl.text,
        clearPhone: phone.isEmpty,
        bioOrNotes: bio.isEmpty ? null : bio,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final dob = _dateOfBirth;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(AppLocalizations.of(context).editProfileLabel),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('profile_full_name_field'),
              controller: _fullNameCtrl,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).fullNameLabel,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: TextField(
                    key: const ValueKey('profile_age_field'),
                    controller: _ageCtrl,
                    readOnly: true,
                    enableInteractiveSelection: false,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context).ageLabel,
                      hintText: '—',
                      helperText: AppLocalizations.of(context)
                          .ageAutoCalculatedFromDob,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('profile_dob_button'),
                    onPressed: _pickDateOfBirth,
                    icon: const Icon(Icons.cake_outlined, size: 16),
                    label: Text(
                      dob == null
                          ? AppLocalizations.of(context).setDateOfBirth
                          : '${dob.day.toString().padLeft(2, '0')}/${dob.month.toString().padLeft(2, '0')}/${dob.year}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _occupationCtrl,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).occupationLabel,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).emailIdLabel,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)
                    .phoneNumberWithCountry(account.phoneCountryCode ?? '+91'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bioCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).goalNotesOptional,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context).cancel),
        ),
        FilledButton(
          key: const ValueKey('profile_save_button'),
          onPressed: _save,
          child: Text(AppLocalizations.of(context).save),
        ),
      ],
    );
  }
}
