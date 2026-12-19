import 'package:material_ui/material_ui.dart';
import 'package:mymoney/features/account/widgets/account_actions.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/auth_service.dart';
import 'package:mymoney/features/auth/services/otp_delivery_service.dart';
import 'package:mymoney/features/auth/widgets/phone_link_dialog.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/theme/app_theme.dart';

/// Account profile, verification badges, multi-account switcher,
/// `Add another account`, and `Log out` view.
class AccountScreen extends StatefulWidget {
  final AuthService authService;
  final ThemePalette palette;
  final OtpDeliveryGateway? otpGateway;

  const AccountScreen({
    super.key,
    required this.authService,
    required this.palette,
    this.otpGateway,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String? _vaultPath;
  CloudSyncConfig _syncConfig = const CloudSyncConfig();

  @override
  void initState() {
    super.initState();
    widget.authService.addListener(_onAuthChanged);
    CloudSyncService.instance.addListener(_onSyncChanged);
    _loadVaultPath();
    _loadSyncConfig();
  }

  @override
  void dispose() {
    widget.authService.removeListener(_onAuthChanged);
    CloudSyncService.instance.removeListener(_onSyncChanged);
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

  void _onAuthChanged() {
    if (mounted) {
      setState(() {});
      _loadVaultPath();
    }
  }

  Future<void> _loadVaultPath() async {
    final acc = widget.authService.currentAccount;
    if (acc == null) return;
    final dir = await AccountStorageService.instance.accountDirectory(acc.id);
    if (mounted) setState(() => _vaultPath = dir.path);
  }

  Future<void> _openEditProfile(UserAccount account) async {
    final fullNameCtrl = TextEditingController(text: account.fullName);
    final ageCtrl = TextEditingController(text: account.age?.toString() ?? '');
    final occupationCtrl = TextEditingController(text: account.occupation);
    final emailCtrl = TextEditingController(text: account.email);
    final phoneCtrl = TextEditingController(text: account.phoneNumber ?? '');
    final bioCtrl = TextEditingController(text: account.bioOrNotes ?? '');
    DateTime? dob = account.dateOfBirth;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text('Edit Profile'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fullNameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Age'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: dob ?? DateTime(2000, 1, 1),
                            firstDate: DateTime(1920),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setModalState(() => dob = picked);
                          }
                        },
                        icon: const Icon(Icons.cake_outlined, size: 16),
                        label: Text(
                          dob == null
                              ? 'Set DOB'
                              : '${dob!.day.toString().padLeft(2, '0')}/${dob!.month.toString().padLeft(2, '0')}/${dob!.year}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: occupationCtrl,
                  decoration: const InputDecoration(labelText: 'Occupation'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email ID'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number (${account.phoneCountryCode ?? '+91'})',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bioCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Goal / Notes (Optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await widget.authService.updateProfile(
        fullName: fullNameCtrl.text,
        age: int.tryParse(ageCtrl.text.trim()),
        clearAge: ageCtrl.text.trim().isEmpty,
        dateOfBirth: dob,
        occupation: occupationCtrl.text,
        email: emailCtrl.text,
        phoneNumber: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text,
        clearPhone: phoneCtrl.text.trim().isEmpty,
        bioOrNotes: bioCtrl.text.trim().isEmpty ? null : bioCtrl.text.trim(),
      );
    }

    fullNameCtrl.dispose();
    ageCtrl.dispose();
    occupationCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    bioCtrl.dispose();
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
    if (verified) {
      await widget.authService.markEmailVerified(
        cloudUserId: captured?.cloudUserId,
        accessToken: captured?.accessToken,
        refreshToken: captured?.refreshToken,
      );
    }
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
    final verified = await launchPhoneOrEmailOtpScreen(
      context: context,
      account: account,
      mode: OtpChannelMode.verifyPhone,
      gateway: widget.otpGateway,
    );
    if (verified) {
      await widget.authService.markPhoneVerified();
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.authService.currentAccount;
    final theme = Theme.of(context);
    final palette = widget.palette;

    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: const Center(child: Text('No active account signed in.')),
      );
    }

    final signedIn = widget.authService.signedInAccounts;
    final dobText = account.dateOfBirth == null
        ? 'Not set'
        : '${account.dateOfBirth!.day.toString().padLeft(2, '0')}/${account.dateOfBirth!.month.toString().padLeft(2, '0')}/${account.dateOfBirth!.year}';

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Account'),
        actions: [
          TextButton.icon(
            onPressed: () => _openEditProfile(account),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Profile'),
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
                          ? 'Phone verified'
                          : (account.hasPhone ? 'Verify phone' : 'Link phone'),
                      verified: account.phoneVerified,
                      icon: Icons.phone_android_rounded,
                      onTap: account.phoneVerified
                          ? null
                          : () => _verifyOrLinkPhone(account),
                    ),
                    _verificationChip(
                      label: account.emailVerified
                          ? 'Email verified'
                          : 'Verify email',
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
                  'PERSONAL PROFILE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow(Icons.badge_outlined, 'Full Name', account.fullName),
                _detailRow(
                  Icons.cake_outlined,
                  'Age',
                  account.age != null ? '${account.age} yrs' : 'Not set',
                ),
                _detailRow(
                  Icons.calendar_today_outlined,
                  'Date of Birth',
                  dobText,
                ),
                _detailRow(
                  Icons.work_outline_rounded,
                  'Occupation',
                  account.occupation,
                ),
                _detailRow(Icons.mail_outline_rounded, 'Email ID', account.email),
                _detailRow(
                  Icons.phone_outlined,
                  'Phone Number',
                  account.hasPhone ? account.formattedPhone : 'Not linked',
                ),
                if (account.bioOrNotes != null && account.bioOrNotes!.isNotEmpty)
                  _detailRow(
                    Icons.notes_rounded,
                    'Goal / Notes',
                    account.bioOrNotes!,
                  ),
                if (_vaultPath != null)
                  _detailRow(
                    Icons.folder_special_outlined,
                    'Isolated Vault Folder',
                    _vaultPath!,
                  ),
              ],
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
                      'SWITCH SIGNED-IN ACCOUNT',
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
                                label: const Text('Active'),
                                backgroundColor:
                                    palette.accent.withValues(alpha: 0.14),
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
                            const Text(
                              'Cloud Sync',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              CloudSyncService.instance.lastStatusMessage ??
                                  (!_syncConfig.hasSupabase
                                      ? 'Saved locally on this device · Cloud sync standby'
                                      : (!account.emailVerified
                                            ? 'Verify your email above to sync across macOS, Android & Web'
                                            : (CloudSyncService.instance.pendingCount >
                                                      0
                                                  ? '${CloudSyncService.instance.pendingCount} changes ready to sync across devices'
                                                  : 'Ready to sync across macOS, Android & Web'))),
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
                          onPressed: CloudSyncService.instance.isSyncing
                              ? null
                              : () async {
                                  final result = await CloudSyncService.instance
                                      .syncNow(account: account);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(result.message)),
                                    );
                                  }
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
                            CloudSyncService.instance.isSyncing
                                ? 'Syncing...'
                                : 'Sync Now',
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
                    title: const Text(
                      'Auto-sync when online',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: _syncConfig.autoSyncEnabled,
                    onChanged: (enabled) async {
                      final updated = _syncConfig.copyWith(
                        autoSyncEnabled: enabled,
                      );
                      await updated.save();
                      if (mounted) {
                        setState(() => _syncConfig = updated);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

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
              title: const Text(
                'Add another account',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Add existing account or create a new isolated profile',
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
              title: const Text(
                'Log out',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB91C1C),
                ),
              ),
              subtitle: const Text(
                'Sign out safely while preserving your account vault on disk',
              ),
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
              title: const Text(
                'Delete Account',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF991B1B),
                ),
              ),
              subtitle: const Text(
                'Permanently delete this profile, credentials & account vault folder',
              ),
              onTap: () async {
                final deleted = await confirmAndDeleteAccount(
                  context: context,
                  authService: widget.authService,
                );
                if (deleted && context.mounted) {
                  await Navigator.of(context).maybePop();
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
      avatar: Icon(verified ? Icons.verified_rounded : icon, size: 16, color: fg),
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
